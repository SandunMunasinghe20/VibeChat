import http from "http";
import app from "./app.js";
import {Server} from "socket.io";
import Message from "./src/models/chatModel.js";
import mongoose from "mongoose";

const server = http.createServer(app);


const io = new Server(server,{
    cors:{
        origin: "*",
        method: ["POST","PUT","GET","DELETE","OPTIONS","PATCH"],
    }
});


//track online users
const onlineUsers = new Map();


io.on('connection', (socket) => {
    console.log("user connected: ",socket.id);

    //client send his userid after connection
    socket.on("register" ,(userId)=>{
        onlineUsers.set(userId,socket.id);
        socket.join(userId);
        console.log("User Registered: ",userId);
    });

    socket.on("sendMessage",async (data)=>{
        const {sender ,receiver,message} = data;
console.log("sender is : ",sender+" receiver ",receiver);
        if(!sender || !receiver || !message){
            return;
        }
        try{
            //save to db
            const newMessage = new Message({sender,receiver,message});
            await newMessage.save();

            //emit msg to receiver
            io.to(receiver.toString()).emit("newMessage",{
                message: newMessage.message,
                sender: newMessage.sender,
                receiver: newMessage.receiver,
                createdAt: newMessage.createdAt,
            });
            //emit chat list
            io.to(receiver.toString()).emit("chat_list_updated", {
                message: newMessage.message,
                sender: newMessage.sender,
                receiver: newMessage.receiver,
                createdAt: newMessage.createdAt,
            });
            //io.to(sender.toString()).emit("chat_list_updated", { sender, receiver });
            io.to(sender.toString()).emit("chat_list_updated", {
                message: newMessage.message,
                sender: newMessage.sender,
                receiver: newMessage.receiver,
                createdAt: newMessage.createdAt,
            });

            console.log("Message sent successfull");
        }catch (err){
            console.error("Failed to save message");
        }

    });

    socket.on('disconnect', () => {
        //remove online users
        for (const [userId,socketId] of onlineUsers){
            if (socket.id === socketId) {
                onlineUsers.delete(userId);
                console.log("User disconnected: ",userId);
                break;
            }
        }
    });
});

const port = process.env.PORT || 3000;

//connect to mongodb db
mongoose.connect("mongodb://localhost:27017/VibeChat")
    .then(() => {
        console.log("Connected to DB");
        server.listen(port,()=>{
            console.log("Successfully connected to DB");
            console.log("Listening on port "+port);
        });
    })
    .catch((err) => {
        console.error(err);
        process.exit(1);
    });

export {io};