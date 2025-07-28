import http from "http";
import app from "./app.js";
import {Server} from "socket.io";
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