import express from "express";
import {updateUser,deleteUser,getUserById} from "../controllers/userController.js";
import {authenticateUser} from "../controllers/authController.js";

const router = express.Router();

//update user
router.put("/updateUser",authenticateUser, updateUser);
router.delete("/deleteUser",authenticateUser,deleteUser);
router.get("/:userId",authenticateUser,getUserById);

export default router;