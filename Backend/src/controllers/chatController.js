import User from "../models/userModel.js";
import Message from "../models/chatModel.js";
import {io} from "../../server.js";

//send msg
export const sendMessage = async (req,res,io) => {
    const {message,sender,receiver} = req.body;

    //check req data
    if(!message){
        return res.status(400).send({message:"Message not found"});
    }
    if(!sender || !receiver){
        return res.status(400).send({message:"Invalid sender or receiver"});
    }

    console.log("sender "+sender+" receiver "+receiver+" message"+message);
    //check for users
    const existingSender = await User.findById(sender);
    if(!existingSender){
        return res.status(400).send({message:"Invalid sender"});
    }
    const existingReceiver = await User.findById(receiver);
    if(!existingReceiver){
        return res.status(400).send({message:"Invalid receiver"});
    }

    //create new message to save in db
    const newMessage = new Message({
       sender,
        receiver,
        message,
    });
    await newMessage.save();

    //real time send to receiver
    io.to(receiver.toString()).emit("newMessage", {
        message: newMessage.message,
        sender: newMessage.sender,
        receiver: newMessage.receiver,
        createdAt: newMessage.createdAt,
    });

    return res.status(201).send({message:"Message sent Successfully"});

}


export const getInbox = async (req,res) => {
    //const sender = req.user.id;
    const {sender,receiver} = req.body;

    console.log("Sending inbox "+sender+" from DB "+receiver+" to DB");

    if(!sender || !receiver){
        return res.status(400).send({message:"Invalid sender"});
    }

    try {
        const messages = await Message.find({
            $or: [
                {sender, receiver},
                {sender: receiver, receiver: sender}, // include both directions
            ],
        }) .sort({createdAt:-1});

        return res.status(200).send({messages});
    }catch (error) {
        return res.status(400).send({message:"Unable to get inbox"});
    }

}