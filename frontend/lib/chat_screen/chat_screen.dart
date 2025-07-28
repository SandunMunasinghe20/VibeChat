import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../colors.dart';

class ChatScreen extends StatefulWidget {
  final String receiverId;

  const ChatScreen({super.key, required this.receiverId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgController = TextEditingController();
  final _storage = FlutterSecureStorage();

  String? _token;
  String? _currentUserId;
  late String _receiverId;
  //String _receiverId = "687d13f1e05a4ae52d4eb9d7"; //"687f5131120444024a78bedc";

  String? _receiverUsername;
  String? _receiverProfilePic;

  //inbox msgs
  List<dynamic> _messages = [];

  @override
  void initState() {
    super.initState();
    _receiverId = widget.receiverId;
    _init();
  }

  Future<void> _init() async {
    await _loadTokenAndIds();
    if (_token != null) {
      await _getReceiverById(_receiverId);
      await _getInbox(context);
    } else {
      print("No token found");
    }
  }

  Future<void> _loadTokenAndIds() async {
    final token = await _storage.read(key: "auth-token");
    final currentUserId = await _storage.read(key: "currentUserId");
    final receiverId = await _storage.read(key: "receiverId");

    print("auth token is $token");
    print("current user id $currentUserId");

    setState(() {
      _token = token;
      _currentUserId = currentUserId;
      //_receiverId = receiverId;
    });
  }

  //get receiver
  Future<void> _getReceiverById(String userId) async {
    final url = Uri.parse("http://localhost:3000/api/user/$userId");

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
        final profilePic = data['profilePic'];

        print("data is $data");

        setState(() {
          _receiverUsername = username;
          _receiverProfilePic = profilePic;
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
  Future<void> _sendMessage(BuildContext context) async {
    print("Sender: $_currentUserId");
    print("Receiver: $_receiverId");

    final url = Uri.parse("http://localhost:3000/api/msg/send");

    final body = jsonEncode({
      "message": _msgController.text,
      "sender": _currentUserId,
      "receiver": _receiverId,
    });

    print("body is " + body);

    try {
      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_token",
        },
        body: body,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        _msgController.clear();
        print("Message Sent");
        //update chat
        await _getInbox(context);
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

  //get Inbox
  Future<void> _getInbox(BuildContext context) async {
    final url = Uri.parse(
      "http://localhost:3000/api/msg/chat/$_currentUserId/$_receiverId",
    );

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
        print("Inbox fetched successfuly");
        print(" inbox fetched : $messages");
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
            backgroundImage: NetworkImage('./avatar.jpg'),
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
            Text(
              "online",
              style: TextStyle(fontSize: 12, color: Colors.lightGreenAccent),
            ),
          ],
        ),
        actions: [
          IconButton(icon: Icon(Icons.call), onPressed: () {}),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert),
            onSelected: (value) {},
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
          ),
          const SizedBox(width: 8),
        ],
      ),

      //messages
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                bool isSender = msg['sender'] == _currentUserId;

                return Align(
                  alignment: isSender
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    padding: EdgeInsets.all(12),
                    margin: EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: isSender ? primaryColor : Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      msg['message'] ?? '',
                      style: TextStyle(
                        color: isSender ? Colors.white : Colors.black,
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
                    onSubmitted: (value) => _sendMessage(context),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _sendMessage(context),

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
