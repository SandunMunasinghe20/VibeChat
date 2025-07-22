import express from 'express';
import dotenv from 'dotenv';
import cors from 'cors';
import mongoose from "mongoose";
import authRoutes from './src/routes/authRoutes.js';
import userRoutes from './src/routes/userRoutes.js';
import chatRoutes from './src/routes/chatRoutes.js';
import {Server} from "socket.io";
import http from 'http';
import * as fs from "node:fs";
import * as path from "node:path";
import { fileURLToPath } from 'url';


dotenv.config();


const port = process.env.PORT || 3000;

//console.log(process.env.SECRET_KEY);

const app = express();


//create https server instance
const server = http.createServer(app);

//pass server to  socket.io
const io = new Server(server,{
    cors:{
        origin: "*",
        methods: ["GET", "POST", "PUT", "PATCH", "DELETE"],
    }
});

//to allow body passing
app.use(express.json());

//enable cors for all origins
app.use(cors());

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

//connect to mongo db

console.log("Trying to connect to DB");
try {
    mongoose.connect("mongodb://localhost:27017/VibeChat");
    console.log("Connected to DB");

    server.listen(port, () => {
        console.log("Listening on port " + port);
    })
}catch(err) {
    console.error(err);
    process.exit(1);
}




app.use('/api/auth',authRoutes);
app.use('/api/user',userRoutes);
app.use('/api/msg',chatRoutes);

//update user
//app.post('/api/user',authenticateUser,updateUser);

// find route not found
app.use((req, res) => {
    console.log("404 hit for: ", req.method, req.url);
    res.status(404).send("Route not found");
});


export {io};