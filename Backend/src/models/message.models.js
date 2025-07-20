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

    profilePic: {
        type: String,
        default: "https://default-avatar.com/avatar.png"
    },

    message:{
        type:String,
        ref:"Message",
        required:true
    },

    read:{
        type:Boolean,
        default:false
    },

    deliver:{
        type:Boolean,
        default:false
    }

},{timestamps:true});

export default mongoose.model("Message", messageSchema);