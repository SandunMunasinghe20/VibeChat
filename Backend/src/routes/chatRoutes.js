

import express from "express";

const router = express.Router();


app.get("/hello",(req,res)=>{
    res.json({message:"Hello World"});
});