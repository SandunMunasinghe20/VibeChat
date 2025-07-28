import express from "express";
import dotenv from "dotenv";
import cors from "cors";
import authRoutes from "./src/routes/authRoutes.js";
import userRoutes from "./src/routes/userRoutes.js";
import chatRoutes from "./src/routes/chatRoutes.js";

dotenv.config();


const app = express();

//to allow json body usage
app.use(express.json());

//to handle cors
app.use(cors());


//routes

app.use('/api/auth',authRoutes);
app.use('/api/user',userRoutes);
app.use('/api/msg',chatRoutes);

// find route not found
app.use((req, res) => {
    console.log("404 hit for: ", req.method, req.url);
    res.status(404).send("Route not found");
});

export default app;