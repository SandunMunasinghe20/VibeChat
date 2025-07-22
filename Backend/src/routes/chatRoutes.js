

import express from "express";
import {authenticateUser} from "../controllers/authController.js";
import {sendMessage} from "../controllers/chatController.js";

const router = express.Router();


router.post('/send',authenticateUser,sendMessage);


export default router;