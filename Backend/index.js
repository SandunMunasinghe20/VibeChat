import express from 'express';
import dotenv from 'dotenv';
import cors from 'cors';
import mongoose from "mongoose";

//importing funcs
import {registerUser} from "./src/controllers/authController.js";

dotenv.config();
const port = process.env.PORT || 3000;


const app = express();
//to allow body passing
app.use(express.json());

//enable cors for all origins
app.use(cors());

console.log("Trying to connect to DB");
try {
    mongoose.connect("mongodb://localhost:27017/VibeChat");
    console.log("Connected to DB");

    app.listen(port,()=>{
        console.log("Server started on port " + port);
    });

}catch(err) {
    console.error(err);
    process.exit(1);
}


app.get('/', (req, res) => {
    res.status(200).send({
        message: 'Hello World!',
        id:1
    })
})

//register a user
app.post('/api/auth/register', registerUser);


// find route not found
app.use((req, res) => {
    console.log("404 hit for: ", req.method, req.url);
    res.status(404).send("Route not found");
});