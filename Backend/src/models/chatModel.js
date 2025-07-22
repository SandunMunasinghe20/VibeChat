import mongoose from "mongoose";
import * as http from "node:http";


const messageSchema = mongoose.Schema({

    sender:{
        type:mongoose.Schema.Types.ObjectId,
        ref:"User",
        required:true
    },

    receiver:{
        type:mongoose.Schema.Types.ObjectId,
        ref:"User",
        required:true
    },

    message:{
        type:String,
        required:true
    },

    readAt:{
        type:Date,
        default:null,
    },

    deliveredAt:{
        type:Date,
        default:null,
    }

},{timestamps:true});

export default mongoose.model("Message", messageSchema);