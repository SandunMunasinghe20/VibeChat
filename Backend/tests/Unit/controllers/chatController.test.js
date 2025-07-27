import Message from "../../../src/models/chatModel.js";
import mongoose from "mongoose";
import {sendMessage} from "../../../src/controllers/chatController.js";


//mock chat model
jest.mock("../../../src/models/chatModel.js");

describe('Chat Controller', () => {
    let req,res,mockIO;

    beforeEach(() => {
        req = {params: {}, body: {}, user: {}};
        res = {
            status: jest.fn().mockReturnThis(),
            send: jest.fn().mockReturnThis(),
            json: jest.fn().mockReturnThis(),
        };

        mockIO = {
            to: jest.fn(() => ({
                emit: jest.fn(),
            })),
        };
    });


    //send message tests
    describe('sendMessage', () => {

        it('should return 404 if msg not found', async () => {
            req.body.message = null;

            await sendMessage(req,res,mockIO);
            expect(res.status).toHaveBeenCalledWith(400);
            expect(res.send).toHaveBeenCalledWith({message:"Message not found"});
        });


    });

});