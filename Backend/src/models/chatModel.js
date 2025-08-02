import mongoose from "mongoose";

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

    deliveredAt:{
        type:Date,
        default:null,
    },
    //msg view time
    viewedAt:{
        type:Date,
        default:null,
    }

},{timestamps:true});

export default mongoose.model("Message", messageSchema);