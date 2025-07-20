import bcrypt from "bcrypt";
import User from "../models/user.models.js";

export const registerUser = async (req, res) => {
    try{
        //extract data from req
        const {username,email,mobile,password,firstName,lastName,profilePic} = req.body;

        //return if required data are null
        if(!username || !email || !password ){
            return res.status(400).json({message:"You need to fill all fields except Profile Picture"});
        }

        //check for existing users
        const existingUser = await User.findOne({
            $or:[
                {username: username},
                {email:email},
                //{mobile:mobile},
            ]
        });

        //invalid email check
        if (!/\S+@\S+\.\S+/.test(email)) {
            return res.status(400).json({message:"Invalid email format"});
        }


        if(existingUser){
            return res.status(400).json({message:"User already exist"});
        }

        //bcrypt pass
        const bcryptPassword = await bcrypt.hash(password, 10);

        //create new user
        const newUser = new User({
            username:username,
            email:email,
            password:bcryptPassword ,
            firstName:firstName || "",
            lastName:lastName || "",
            profilePic:profilePic || "",
            mobile:mobile || "",

        })

        //save new user
        await newUser.save();

        //success resp
        return res.status(201).json({message:"Successfully registered"});

    }catch (err){
        console.error("Error registering user:", err);
        res.status(500).json({ message: "Server error" });
    }
}