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

function emitOnlineUsers(){
    io.emit("onlineUsers", Array.from(onlineUsers.keys()));
}

io.on('connection', (socket) => {
    console.log("user connected: ",socket.id);

    //client send his userid after connection
    socket.on("register" ,(userId)=>{
        onlineUsers.set(userId,socket.id);
        socket.join(userId);
        console.log("User Registered: ",userId);

        emitOnlineUsers();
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
                _id: newMessage._id,
                message: newMessage.message,
                sender: newMessage.sender,
                receiver: newMessage.receiver,
                deliveredAt: newMessage.deliveredAt,
                viewedAt: newMessage.viewedAt,
                createdAt: newMessage.createdAt,
            });
            //emit chat list
            io.to(receiver.toString()).emit("chat_list_updated", {
                _id: newMessage._id,
                message: newMessage.message,
                sender: newMessage.sender,
                receiver: newMessage.receiver,
                deliveredAt: newMessage.deliveredAt,
                viewedAt: newMessage.viewedAt,
                createdAt: newMessage.createdAt,
            });
            //io.to(sender.toString()).emit("chat_list_updated", { sender, receiver });
            io.to(sender.toString()).emit("chat_list_updated", {
                _id: newMessage._id,
                message: newMessage.message,
                sender: newMessage.sender,
                receiver: newMessage.receiver,
                deliveredAt: newMessage.deliveredAt,
                viewedAt: newMessage.viewedAt,
                createdAt: newMessage.createdAt,
            });

            console.log("Message sent successfull");
        }catch (err){
            console.error("Failed to save message");
        }

    });

    //msg view
    socket.on("messageViewed", async ({ messageId }) => {
        try {
            const msg = await Message.findById(messageId);
            if (msg && !msg.viewedAt) {
                msg.viewedAt = new Date();
                await msg.save();

                //notify sender
                io.to(msg.sender.toString()).emit("msgViewedUpdate", {
                    messageId: msg._id,
                    viewedAt: msg.viewedAt,
                });
                console.log("Viewed status updated for msg:", msg._id);
            }
        } catch (err) {
            console.error("Error in messageViewed:", err);
        }
    });

    //msg deliver
    socket.on("messageDelivered", async ({ messageId }) => {
        try{
            const msg = await Message.findById(messageId);

            if (msg){
                msg.deliveredAt = new Date();
                await msg.save();

                //notify sender
                io.to(msg.sender.toString()).emit("msgDeliveredUpdate", {
                    messageId:messageId,
                    deliveredAt:msg.deliveredAt,
                });
            }

        }catch (err){
            console.error("Error in messageDelivered:", err);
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

        emitOnlineUsers();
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