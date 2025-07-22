import express, {json} from "express";
import User from "../models/userModel.js";
import mongoose from "mongoose";

export const getUserById = async (req,res) => {
    try {
        console.log("getUserById: ", req.params.userId);
        const userId = req.params.userId;
        if (!userId) {
            return res.status(404).send({message:"User Id not found"});
        }

        if (!mongoose.Types.ObjectId.isValid(userId)) {
            return res.status(400).send({ message: "Invalid user ID format" });
        }

        const existingUser = await User.findById(userId).select("-password");  //exclude pass

        console.log(existingUser);

        if (!existingUser) {
            return res.status(404).send({message:"User does not exist"});
        }
        return res.status(200).json(existingUser);
    }catch(err){
        return res.status(404).send({message:"Error occured while retrieving user"});
    }
}
export const updateUser =async (req, res) => {

    try {
        const userId = req.user.id;
        console.log("userId ", userId);
        console.log("req.user", req.user);
        if (!userId) {
            return res.status(404).send("User Data Update failed");
        }

        const existingUser = await User.findById(userId);
        if (!existingUser) {
            return res.status(404).send("User not found");
        }
        console.log("existingUser:", existingUser);
        console.log("existingUser._id:", existingUser?._id);

        const updatedUser = await User.findByIdAndUpdate(
            userId,
            {$set: req.body},
            {new: true}
        );

        res.status(200).send({message: "User updated successfully.", user: updatedUser});

    } catch (err) {
        res.status(404).send("Error occured while updating user");
    }

}

    export const deleteUser = async (req, res) => {
    try{
    const userId = req.user.id;
        console.log("userId ", userId);
        if (!userId) {
            return res.status(404).send("User Data Delete failed");
        }
        const existingUser = await User.findByIdAndDelete(userId);
        if (!existingUser) {
            return res.status(404).send("User not found");
        }
        console.log("Deleted User:", existingUser);
        return res.status(200).send({message: "User deleted successfully.", user: existingUser});
    }catch(err) {
        res.status(404).send("Error occured while updating user");
    }

}