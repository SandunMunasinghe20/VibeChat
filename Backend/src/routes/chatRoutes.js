import {io} from "../../server.js";
import express from "express";
import {authenticateUser} from "../controllers/authController.js";
import {getInbox, sendMessage,getAllChats} from "../controllers/chatController.js";

const router = express.Router();


router.post("/send",authenticateUser,(req,res)=>{
    sendMessage(req,res,io);
});
router.get("/chat/all/:currentUserId",authenticateUser,getAllChats);

router.get("/chat/:sender/:receiver",authenticateUser,getInbox);

export default router;