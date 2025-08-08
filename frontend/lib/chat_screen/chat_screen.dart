import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
//import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:frontend/chat_screen/all_chats.dart';
import 'package:http/http.dart' as http;
import '../colors.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../service/socketService.dart';
import '../chat_screen/all_chats.dart';

class ChatScreen extends StatefulWidget {
  final String receiverId;

  const ChatScreen({super.key, required this.receiverId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late IO.Socket socket;

  final SocketService socketService = SocketService();
  bool _socketInitialized = false;

  final _msgController = TextEditingController();
  final _storage = FlutterSecureStorage();
  final _editMessageController = TextEditingController();
  //for new msg ciewing
  final ScrollController _scrollController = ScrollController();

  String? _token;
  String? _currentUserId;
  late String _receiverId;
  String? _receiverUsername;

  //inbox msgs
  List<dynamic> _messages = [];
  //online users
  List<String> _onlineUsers = [];

  @override
  void initState() {
    super.initState();
    print("ChatScreen: initState called for ${widget.receiverId}");
    _receiverId = widget.receiverId;
    print("current user is $_receiverId");

    print("\n");
    //online users
    socketService.onlineUsersStream.listen((users) {
      print("online users in chat screeb are : $users");
      if (mounted) {
        setState(() {
          _onlineUsers = users;
        });
      }
    });
    print("online users in chat screen is $_onlineUsers");
    print("before _init()");
    _init();
  }

  Future<void> _init() async {
    print("Chat screen started");

    await _loadTokenAndIds();
    if (_token != null && _currentUserId != null) {
      await _getReceiverById(_receiverId);
      await _getInbox(context);

      if (!_socketInitialized) {
        try {
          await SocketService().init(_currentUserId!, _token!);
          socket = SocketService().getSocket();
          _socketInitialized = true;
        } catch (e, stacktrace) {
          print("Error initializing socket: $e");
          print(stacktrace);
        }
      } else {
        socket = SocketService().getSocket();
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _emitMessageDelivered();
        _emitMessageViewed();
      });

      // Remove previous listeners
      socket.off('newMessage');
      socket.off('msgDeliveredUpdate');
      socket.off('msgViewedUpdate');

      // Listener for new messages
      socket.on('newMessage', (data) {
        final String senderId = data['sender'];
        final String receiverId = data['receiver'];

        final isForThisChat =
            (senderId == _currentUserId && receiverId == _receiverId) ||
            (senderId == _receiverId && receiverId == _currentUserId);

        if (!isForThisChat) {
          print("Unnecessary message ignored");
          return;
        }
        _addMessage(data);
        print('Received new message: $data');

        // Emit message viewed if current user is the receiver
        if (data['receiver'] == _currentUserId) {
          socket.emit('messageViewed', {'messageId': data['_id']});
        }
      });

      // Listener for message delivery updates
      socket.on('msgDeliveredUpdate', (data) {
        setState(() {
          final index = _messages.indexWhere(
            (msg) => msg['_id'] == data['messageId'],
          );
          if (index != -1) {
            _messages[index]['deliveredAt'] = data['deliveredAt'];
          }
        });
      });

      // Listener for message viewed/read updates
      socket.on('msgViewedUpdate', (data) {
        setState(() {
          final index = _messages.indexWhere(
            (msg) => msg['_id'] == data['messageId'],
          );
          if (index != -1) {
            _messages[index]['viewedAt'] = data['viewedAt'];
          }
        });
      });
    } else {
      print("No token found");
    }
  }

  //avoid mem leaks
  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    //socket.dispose();
    if (_socketInitialized) {
      socket.off('newMessage');
      socket.off('msgDeliveredUpdate');
      socket.off('msgViewedUpdate');
      // Optionally: socket.dispose();
    }
    super.dispose();
  }

  void _addMessage(dynamic message) {
    setState(() {
      _messages.add(message);
    });

    // Scroll to bottom after frame build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadTokenAndIds() async {
    final token = await _storage.read(key: "auth-token");
    final currentUserId = await _storage.read(key: "currentUserId");
    //final receiverId = await _storage.read(key: "receiverId");

    // print("auth token is $token");
    print("current user id $currentUserId");

    setState(() {
      _token = token;
      _currentUserId = currentUserId;
      //_receiverId = receiverId;
    });
  }

  //get receiver
  Future<void> _getReceiverById(String userId) async {
    final url = Uri.parse("http://192.168.43.85:3000/api/user/$userId");

    try {
      final response = await http.get(
        url,
        headers: {
          //"Content-Type": "application/json",
          "Authorization": "Bearer $_token",
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final username = data['username'];
        //final profilePic = data['profilePic'];

        //print("data is $data");

        setState(() {
          _receiverUsername = username;
          //_receiverProfilePic = profilePic;
        });
      } else {
        final errmsg = await jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $errmsg'),
            backgroundColor: errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (err) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error Occured while connecting to Server'),
          backgroundColor: errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  //send msg
  void _sendMessageViaSocket() {
    final messageText = _msgController.text.trim();
    if (messageText.isEmpty) return;

    final messagePayload = {
      "sender": _currentUserId,
      "receiver": _receiverId,
      "message": messageText,
    };

    // Emit to server
    socket.emit('sendMessage', messagePayload);

    _addMessage({
      ...messagePayload,
      "createdAt": DateTime.now().toIso8601String(),
    });

    _msgController.clear();
  }

  //get Inbox
  Future<void> _getInbox(BuildContext context) async {
    final url = Uri.parse(
      "http://192.168.43.85:3000/api/msg/chat/$_currentUserId/$_receiverId",
    );

    print('current  user id $_currentUserId');
    //get msgs
    try {
      final response = await http.get(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_token",
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final messages = data['messages'];

        setState(() {
          _messages = messages;
        });
        _scrollToBottom();

        print("Inbox fetched successfuly");
        //print(" inbox fetched : $messages");
      } else {
        final errmsg = await jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $errmsg'),
            backgroundColor: errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (err) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error Occured while connecting to Server'),
          backgroundColor: errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  //edit msg
  Future<void> _editMessage(BuildContext context, String messageId) async {
    final url = Uri.parse(
      "http://192.168.43.85:3000/api/msg/editMessage/$messageId",
    );

    try {
      final response = await http.post(
        url,
        headers: {
          "Authorization": "Bearer $_token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"message": _editMessageController.text}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        await _getInbox(context);
        print("message updated successful");
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data),
            backgroundColor: errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (err) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error Occured while connecting to Server'),
          backgroundColor: errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  //delete message
  Future<void> _deleteMessage(BuildContext context, String messageId) async {
    final url = Uri.parse(
      "http://192.168.43.85:3000/api/msg/deleteMessage/$messageId",
    );

    try {
      final response = await http.delete(
        url,
        headers: {"Authorization": "Bearer $_token"},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        await _getInbox(context);
        print("message deleted successfully");
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data),
            backgroundColor: errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (err) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error Occured while connecting to Server'),
          backgroundColor: errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _emitMessageDelivered() {
    for (var msg in _messages) {
      if (msg['deliveredAt'] == null) {
        socket.emit('messageDelivered', {'messageId': msg['_id']});
      }
    }
  }

  void _emitMessageViewed() {
    for (var msg in _messages) {
      if (msg['viewedAt'] == null && msg['receiver'] == _currentUserId) {
        socket.emit('messageViewed', {'messageId': msg['_id']});
      }
    }
  }

  //msg scroll
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  //delete a chat
  Future<void> _deleteChat(BuildContext context) async {
    final url = Uri.parse("http://192.168.43.85:3000/api/msg/deleteChat");
    final sender = _currentUserId;
    final receiver = _receiverId;

    final body = jsonEncode({"sender": sender, "receiver": receiver});
    try {
      final response = await http.delete(
        url,
        headers: {
          "Authorization": "Bearer $_token",
          "Content-Type": "application/json",
        },
        body: body,
      );
      if (response.statusCode == 200) {
        print("chat successfully deleted");

        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => AllChats()),
          );
        }
      } else {
        final responseBody = jsonDecode(response.body);
        final errorMsg = responseBody['message'] ?? 'Failed to delete chat';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: errorColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (err) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("An error occurred. Please try again."),
            backgroundColor: errorColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }

  Widget _buildStatusIcon(dynamic msg) {
    if (msg['viewedAt'] != null) {
      return Icon(Icons.done_all, size: 16, color: Colors.green); // ✓✓ Viewed
    } else if (msg['deliveredAt'] != null) {
      return Icon(
        Icons.done_all,
        size: 16,
        color: Colors.grey.shade400,
      ); // ✓✓ Delivered
    } else if (msg['createdAt'] != null) {
      return Icon(Icons.done, size: 16, color: Colors.grey.shade400); // ✓ Sent
    } else {
      return Icon(
        Icons.access_time,
        size: 16,
        color: Colors.grey.shade400,
      ); // 🕓 Not sent
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: primaryColor,
        leadingWidth: 70, // Wider to fit avatar
        leading: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: CircleAvatar(
            backgroundImage: AssetImage('default_avatar.png'),
            radius: 20,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _receiverUsername ?? "Loading...",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            //show online
            if (_onlineUsers.contains(_receiverId))
              const Text(
                "online",
                style: TextStyle(fontSize: 12, color: Colors.lightGreenAccent),
              ),
          ],
        ),
        actions: [
          IconButton(icon: Icon(Icons.call), onPressed: () {}),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert),

            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'view_profile',
                child: Text('View Profile'),
              ),
              const PopupMenuItem(value: 'block', child: Text('Block')),
              const PopupMenuItem(
                value: 'delete_chat',
                child: Text('Delete Chat'),
              ),
            ],
            onSelected: (value) {
              if (value == 'delete_chat') {
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: Text("Delete chat?"),
                      actions: [
                        //cancel
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text("Cancel"),
                        ),
                        //delete button
                        TextButton(
                          onPressed: () => {
                            _deleteChat(context),
                            Navigator.pop(context),
                          },
                          child: Text("Delete"),
                        ),
                      ],
                    );
                  },
                );
              } else if (value == 'view_profile') {
                //
              } else if (value == 'block') {
                //
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),

      //messages
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(8),
              itemCount: _messages.length,

              //view msgs
              itemBuilder: (context, index) {
                final msg = _messages[index];
                bool isSender = msg['sender'] == _currentUserId;

                // Parse createdAt time
                DateTime? createdAt;
                if (msg['createdAt'] != null) {
                  createdAt = DateTime.tryParse(msg['createdAt']);
                }
                String timeString = createdAt != null
                    ? "${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}"
                    : "";

                return Align(
                  alignment: isSender
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: GestureDetector(
                    onTapDown: isSender
                        ? (TapDownDetails details) async {
                            final selected = await showMenu<String>(
                              context: context,
                              position: RelativeRect.fromLTRB(
                                details.globalPosition.dx,
                                details.globalPosition.dy,
                                details.globalPosition.dx,
                                details.globalPosition.dy,
                              ),
                              items: [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            );

                            if (selected == 'edit') {
                              // edit msg
                              showDialog(
                                context: context,
                                builder: (context) {
                                  return AlertDialog(
                                    title: Text("Edit Message"),
                                    content: TextField(
                                      controller: _editMessageController,
                                      decoration: InputDecoration(
                                        hintText: "Update message...",
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text("Cancel"),
                                      ),
                                      ElevatedButton(
                                        onPressed: () async {
                                          await _editMessage(
                                            context,
                                            msg['_id'],
                                          );
                                          Navigator.pop(context);
                                        },
                                        child: Text("Save"),
                                      ),
                                    ],
                                  );
                                },
                              );
                              print('Edit message: ${msg['_id']}');
                            } else if (selected == 'delete') {
                              // delete msg
                              showDialog(
                                context: context,
                                builder: (context) {
                                  return AlertDialog(
                                    title: Text("Delete Message"),

                                    //cancel or delete button
                                    actions: [
                                      ElevatedButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text("Cancel"),
                                      ),
                                      TextButton(
                                        onPressed: () => {
                                          _deleteMessage(context, msg['_id']),
                                          Navigator.pop(context),
                                        },
                                        child: Text("Delete"),
                                      ),
                                    ],
                                  );
                                },
                              );
                              print('Delete message: ${msg['_id']}');
                            }
                          }
                        : null,
                    child: Container(
                      padding: EdgeInsets.all(12),
                      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                      decoration: BoxDecoration(
                        color: isSender ? primaryColor : Colors.grey[300],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: isSender
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg['message'] ?? '',
                            style: TextStyle(
                              color: isSender ? Colors.white : Colors.black87,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                timeString,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isSender
                                      ? Colors.white70
                                      : Colors.black54,
                                ),
                              ),
                              if (isSender) ...[
                                const SizedBox(width: 4),
                                _buildStatusIcon(msg),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    decoration: InputDecoration(
                      hintText: "Type a message",
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onSubmitted: (value) => _sendMessageViaSocket(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _sendMessageViaSocket(),

                  icon: Icon(Icons.send, color: primaryColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
