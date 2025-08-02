import User from "../models/userModel.js";
import Message from "../models/chatModel.js";
import mongoose from "mongoose";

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
    try{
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

    io.to(receiver.toString()).emit("chat_list_updated", {sender,receiver});
    io.to(sender.toString()).emit("chat_list_updated", {sender,receiver});
    return res.status(201).send({message:"Message sent Successfully"});

    }catch(err){
        return res.status(400).send({message:"Error occured while sending message"});
    }
}


export const getInbox = async (req,res) => {
    console.log("running getInbox method at server");
    //const sender = req.user.id;
    const {sender,receiver} = req.params;

    //console.log("Sending inbox "+sender+" from DB "+receiver+" to DB");

    if(!sender || !receiver){
        return res.status(400).send({message:"Invalid sender"});
    }

    try {
        const messages = await Message.find({
            $or: [
                {sender, receiver},
                {sender: receiver, receiver: sender}, // include both directions
            ],
        }) //.sort({createdAt:-1});

        return res.status(200).send({messages});
    }catch (error) {
        return res.status(400).send({message:"Unable to get inbox"});
    }

}

export const getAllChats = async (req,res)=>{
    const currentUserIdStr = req.params.currentUserId;

    if(!currentUserIdStr){
        return res.status(400).send({message:"Invalid sender Id"});
    }
    console.log("Getting all chats from DB for the user id ", currentUserIdStr);

    if (!mongoose.Types.ObjectId.isValid(currentUserIdStr)) {
        return res.status(400).send({ message: "Invalid user ID format" });
    }

    const currentUserId = new mongoose.Types.ObjectId(currentUserIdStr);


    try {
        const existingUser = await User.findById(currentUserId);
        if(!existingUser){
            return res.status(400).send({message:"No user Account found"});
        }

        const chatList = await Message.aggregate([
            {
                $match: {
                    $or: [{ sender: currentUserId }, { receiver: currentUserId }],
                },
            },
            {
                $addFields: {
                    chatPartner: {
                        $cond: [{ $eq: ["$sender", currentUserId] }, "$receiver", "$sender"],
                    },
                },
            },
            {
                $sort: { createdAt: -1 },
            },
            {
                $group: {
                    _id: "$chatPartner",
                    lastMessage: { $first: "$message" },
                    lastMessageTime: { $first: "$createdAt" },
                    sender: { $first: "$sender" },
                    receiver: { $first: "$receiver" },

                },
            },
            {
                $lookup: {
                    from: "users",
                    localField: "_id",
                    foreignField: "_id",
                    as: "userInfo",
                },
            },
            {
                $unwind: {
                    path: "$userInfo",
                    preserveNullAndEmptyArrays: true,
                },
            },
            {
                $project: {
                    _id: 0,
                    receiverId: "$_id",
                    lastMessage: 1,
                    lastMessageTime: 1,
                    sender: 1,
                    receiver: 1,
                    receiverName: "$userInfo.username",
                    receiverAvatar: "$userInfo.profilePic",
                    unreadCount: { $literal: 0 },  // TODO: replace with actual unread count logic
                },
            },
            {
                $sort: { lastMessageTime: -1 },
            },
        ]);



        return res.status(200).send({chatList});

    }catch (error) {
        return res.status(400).send({message:"Unable to get your chats"});
    }

}

//update msg
export const updateMessage = async (req,res) => {
    //msg id
    const messageId = req.params.messageId;
    const newMessage = req.body.message;

    console.log("messageId ", messageId + " newMessage", newMessage+" for editMessage");

    if(!messageId){
        return res.status(400).send({message:"No message ID found"});
    }
    if(!newMessage){
        return res.status(400).send({message:"No message to update"});
    }

    if (!mongoose.Types.ObjectId.isValid(messageId)) {
        return res.status(400).send({message:"Invalid sender Id"});
    }

    try{
    //find msg and update
    const messageUpdated = await Message.findByIdAndUpdate(messageId,{
        message:newMessage,
        updatedAt: new Date(),
    });

    if(!messageUpdated){
        return res.status(400).send({message:"Message Update failed"});
    }

    return res.status(200).send({messageUpdated});
        }catch (error) {
        return res.status(400).send({message:"Error Occured while updating message"});
    }

}

export const deleteMessage = async (req,res) => {
    const messageId = req.params.messageId;
    if (!messageId){
        return res.status(400).send({message:"No message ID found"});
    }
    if(!mongoose.Types.ObjectId.isValid(messageId)) {
        return res.status(400).send({message:"Invalid message ID format"});
    }

    try {
        //delete msg
        const deletedMessage = await Message.findByIdAndDelete(messageId);
        if (!deletedMessage) {
            return res.status(400).send({message: "Message Delete failed"});
        }
        return res.status(200).send({message: "Message Deleted"});
    }catch (error) {
        return res.status(400).send({message:"Error occured while deleting message"});
    }
}

//delete a chat
export const deleteChat = async (req,res) =>{
    const {sender, receiver} = req.body;

    //no ids
    if(!sender || !receiver){
        return res.status(400).send({message:"Sender or Receiver is missing"});
    }
    //id format
    if(!mongoose.Types.ObjectId.isValid(sender) || !mongoose.Types.ObjectId.isValid(receiver)){
        return res.status(400).send({message:"Invalid Id format"});
    }

    try {
        //find chat
        const chat = await Message.deleteMany({
            $or: [
                {sender, receiver},
                {sender: receiver, receiver: sender}, // include both directions
            ],
        });
        if (!chat) {
            return res.status(400).send({message: "No chat found"});
        }
        return res.status(200).send({message: "Chat deleted successfully"});
    }catch (error) {
        return res.status(400).send({message:"Error occured while deleting chat"});
    }
}