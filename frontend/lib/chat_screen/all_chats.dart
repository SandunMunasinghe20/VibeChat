//import 'dart:io';
//import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:frontend/chat_screen/chat_screen.dart';
import 'package:frontend/service/socketService.dart';
import '../colors.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:socket_io_client/socket_io_client.dart' as IO;
//import '../main.dart';

class AllChats extends StatefulWidget {
  const AllChats({super.key});

  @override
  State<AllChats> createState() => _AllChatsState();
}

class _AllChatsState extends State<AllChats> with RouteAware {
  final SocketService socketService = SocketService();
  bool _socketInitialized = false;

  final _storage = FlutterSecureStorage();

  String? _token;
  String? _currentUserId;
  //String? _receiverId;
  //bool _subscribed = false;
  //String? _receiverUsername;
  //String? _receiverProfilePic;

  //bool _isNavigating = false;

  List<dynamic> _chatList = [];
  List<String> _onlineUsers = [];

  @override
  void initState() {
    super.initState();
    _init();

    //online users
    socketService.onlineUsersStream.listen((users) {
      if (mounted) {
        setState(() {
          _onlineUsers = users;
        });
      }
    });
  }

  @override
  void dispose() {
    final socket = socketService.getSocket();
    socket.off("chat_list_updated");
    socket.off("newMessage");

    super.dispose();
  }

  @override
  void didPopNext() {
    print('Returned to AllChats, refreshing chat list');

    _getAllChats(context);

    final socket = socketService.getSocket();

    if (!socket.connected) {
      socket.connect();
    }
    // Rebind listener safely
    socket.off("chat_list_updated");
    socket.on("chat_list_updated", (data) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _getAllChats(context);
      }
    });
  }

  Future<void> _init() async {
    await _loadTokenAndIds();

    if (_token != null && _currentUserId != null) {
      await _getAllChats(context);

      //  Init socket if not
      if (!_socketInitialized) {
        await socketService.init(_currentUserId!, _token!);
        _socketInitialized = true;
      }

      _initSocket();
    } else {
      print("No token found");
    }
  }

  Future<void> _loadTokenAndIds() async {
    final token = await _storage.read(key: "auth-token");
    final currentUserId = await _storage.read(key: "currentUserId");

    //print("auth token is $token");
    print("current user id $currentUserId");

    setState(() {
      _token = token;
      _currentUserId = currentUserId;
      //_receiverId = receiverId;
    });
  }

  void _initSocket() {
    final socket = socketService.getSocket();

    if (!socket.connected) {
      socket.connect(); //connect to sock if not connected yet
    }

    // Remove previous listeners
    socket.off("chat_list_updated");
    socket.off("newMessage");

    socket.on("chat_list_updated", (data) {
      print("chat_list_updated: $data");
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _getAllChats(context);
      }
    });

    socket.on("newMessage", (data) {
      if (!mounted) return;
      print("new message found: $data");
      _getAllChats(context);
    });

    socket.onDisconnect((_) {
      print("Disconnected");
      socket.connect(); // Try reconnect
    });

    socket.onError((err) => print("Socket Error: $err"));
  }

  //get all chats
  Future<void> _getAllChats(BuildContext context) async {
    final url = Uri.parse(
      "http://192.168.43.85:3000/api/msg/chat/all/$_currentUserId",
    );

    //get chats
    try {
      final response = await http.get(
        url,
        headers: {"Authorization": "Bearer $_token"},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final chats = data['chatList'];

        setState(() {
          _chatList = chats;
        });

        print("All Chats fetched successfuly");
        //print("Chats fetched : $chats");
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
      appBar: AppBar(title: const Text("Chats"), backgroundColor: primaryColor),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _chatList.length,
        itemBuilder: (context, index) {
          //get data from list fetched
          final chat = _chatList[index];
          final lastMsg = chat['lastMessage'] ?? '';
          final username = chat['receiverName'] ?? 'Unknown';
          final avatar = chat['receiverAvatar'] ?? '';
          final time = chat['lastMessageTime'] ?? '';
          final unreadCount = chat['unreadCount'] ?? 0;

          return ListTile(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatScreen(
                    receiverId: chat['receiverId'],
                    //receiverUsername: chat['username'],
                  ),
                ),
              ).then((_) {
                _getAllChats(context); // Refresh when coming back
              });
            },

            leading: Stack(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundImage: avatar.isNotEmpty
                      ? NetworkImage(avatar)
                      : const AssetImage('default_avatar.png') as ImageProvider,
                ),
                if (_onlineUsers.contains(chat['receiverId']))
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white, // to make it stand out
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            title: Text(
              username,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              lastMsg,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(time, style: const TextStyle(fontSize: 12)),
                if (unreadCount > 0)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      unreadCount.toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
