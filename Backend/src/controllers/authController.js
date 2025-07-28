import bcrypt from "bcrypt";
import User from "../models/userModel.js";
import jwt from "jsonwebtoken";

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



//login
export const loginUser = async (req, res) => {
    const {email, password} = req.body;
    if (!email || !password) {
        return res.status(400).send({message: "Email or password is missing"});
    }
    //check db for exist user by email
    const existingUser = await User.findOne({
        email: email
    });
    if (!existingUser) {
        return res.status(400).send({message: "No user found with this email"});
    }
    //comp pass
    const isPasswordMatch = await bcrypt.compare(password, existingUser.password);

    if (!isPasswordMatch) {
        return res.status(400).send({message: "Invalid password."});
    }

    const idString = existingUser._id.toString();
    //console.log("User ID string:", idString);

    //success so return jwt
    const jwtToken = jwt.sign({id:idString,email: email}, process.env.SECRET_KEY, {expiresIn: "12h"});

    return res.status(200).json({
        message: "Login Successful",
        userId:idString,
        token: jwtToken
    });
}
    export const authenticateUser = async (req, res,next) => {
        try {
            const authHeader = req.headers["authorization"];
            if (!authHeader)
                return res.status(401).json({ message: "Authorization header missing" });

            const token = authHeader.split(" ")[1]; //remove bearer part
            if (!token)
                return res.status(401).json({ message: "Token missing" });

            //verify token
            const decoded = jwt.verify(token, process.env.SECRET_KEY);

            req.user = decoded;

            next();
        }catch (err){
            return res.status(401).send({message:"You are Unauthorized"});
        }
    }


