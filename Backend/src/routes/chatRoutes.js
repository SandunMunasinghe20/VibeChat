import {io} from "../../server.js";
import express from "express";
import {authenticateUser} from "../controllers/authController.js";
import {
    getInbox,
    sendMessage,
    getAllChats,
    updateMessage,
    deleteMessage,
    deleteChat
} from "../controllers/chatController.js";

const router = express.Router();


router.post("/send",authenticateUser,(req,res)=>{
    sendMessage(req,res,io);
});
router.get("/chat/all/:currentUserId",authenticateUser,getAllChats);

router.get("/chat/:sender/:receiver",authenticateUser,getInbox);

router.post("/editMessage/:messageId",authenticateUser,updateMessage);
router.delete("/deleteMessage/:messageId",authenticateUser,deleteMessage);
router.delete("/deleteChat",authenticateUser,deleteChat);


export default router;