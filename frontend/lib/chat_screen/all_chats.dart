import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:frontend/chat_screen/chat_screen.dart';
import '../colors.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../main.dart';

class AllChats extends StatefulWidget {
  const AllChats({super.key});

  @override
  State<AllChats> createState() => _AllChatsState();
}

class _AllChatsState extends State<AllChats> with RouteAware {
  late IO.Socket socket;

  final _storage = FlutterSecureStorage();

  String? _token;
  String? _currentUserId;
  String? _receiverId;

  String? _receiverUsername;
  String? _receiverProfilePic;

  List<dynamic> _chatList = [];

  @override
  void initState() {
    super.initState();
    _init();
    //_initSocket();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    socket.off("chat_list_updated");
    socket.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {
    // Called when you return back to AllChats screen
    print('Returned to AllChats, refreshing chat list');
    _getAllChats(context);
    if (!socket.connected) {
      _initSocket();
    }
  }

  Future<void> _init() async {
    await _loadTokenAndIds();
    if (_token != null) {
      await _getAllChats(context);
      _initSocket();
    } else {
      print("No token found");
    }
  }

  Future<void> _loadTokenAndIds() async {
    final token = await _storage.read(key: "auth-token");
    final currentUserId = await _storage.read(key: "currentUserId");

    print("auth token is $token");
    print("current user id $currentUserId");

    setState(() {
      _token = token;
      _currentUserId = currentUserId;
      //_receiverId = receiverId;
    });
  }

  void _initSocket() {
    socket = IO.io("http://192.168.1.211:3000", <String, dynamic>{
      "transports": ["websocket"],
      "autoConnect": false,
      //"extraHeaders": {"Authorization": "Bearer $_token"},
    });

    socket.connect();

    // Join room for user
    socket.onConnect((_) {
      print("Connected to socket server");

      socket.emit(
        "register",
        _currentUserId,
      ); // your backend should handle this
    });

    socket.off("chat_list_updated");
    // Listen for new chat or message
    socket.on("chat_list_updated", (data) {
      print("Chat list update received: $data");
      _getAllChats(context); // Refresh chat list
    });

    socket.onDisconnect((_) => print("Disconnected"));
    socket.onError((err) => print("Socket Error: $err"));
  }

  //get all chats
  Future<void> _getAllChats(BuildContext context) async {
    final url = Uri.parse(
      "http://192.168.1.211:3000/api/msg/chat/all/$_currentUserId",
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
        print("Chats fetched : $chats");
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
                  builder: (context) =>
                      ChatScreen(receiverId: chat['receiverId']),
                ),
              ).then(
                (_) => {
                  //get new msges wheb returned
                  _getAllChats(context),
                },
              );
            },

            leading: CircleAvatar(
              backgroundImage: avatar.isNotEmpty
                  ? NetworkImage(avatar)
                  : const AssetImage('assets/default_avatar.png')
                        as ImageProvider,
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
