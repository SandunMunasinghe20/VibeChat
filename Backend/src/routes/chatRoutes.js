import {io} from "../../index.js";
import express from "express";
import {authenticateUser} from "../controllers/authController.js";
import {sendMessage} from "../controllers/chatController.js";

const router = express.Router();


router.post("/send",authenticateUser,(req,res)=>{
    sendMessage(req,res,io);
});


export default router;