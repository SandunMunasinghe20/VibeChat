import express, {json} from "express";
import User from "../models/userModel.js";
import mongoose from "mongoose";

export const getUserById = async (req,res) => {
    try {
        console.log("getUserById: ", req.params.userId);

        req.user.id = req.params.userId;
        //id check
        const userId = checkUserId(req, res);
        if (!userId) {
            return;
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
        //check userId
        const userId = checkUserId(req, res);
        if (!userId) {
            return;
        }


        const updatedUser = await User.findByIdAndUpdate(
            userId,
            {$set: req.body},
            {new: true}
        );

        //no user found with id
        if (!updatedUser) {
            return res.status(404).send({message:"User does not exist"});
        }
        //success msg
        res.status(200).send({message: "User updated successfully.", user: updatedUser});

    } catch (err) {
        res.status(404).send("Error occured while updating user");
    }

}

    export const deleteUser = async (req, res) => {
        try {

            const userId = checkUserId(req, res);
            if (!userId) {
                return;
            }

            const existingUser = await User.findByIdAndDelete(userId);
            if (!existingUser) {
                return res.status(404).send({message: "User not found"});
            }
            console.log("Deleted User:", existingUser);
            return res.status(200).send({message: "User deleted successfully."});
        } catch (err) {
            res.status(404).send({message: "Error occured while updating user"});
        }
    }

    export const checkUserId = (req, res) => {
        const userId = req.user?.id;
        if (!userId) {
            res.status(404).send({message:"User Id not found"});
            return null;
        }
        //userId format check
        if (!mongoose.Types.ObjectId.isValid(userId)) {
            res.status(400).send({ message: "Invalid user ID format" });
            return null;
        }
        return userId;
    }

