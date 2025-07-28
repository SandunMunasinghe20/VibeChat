import Message from "../../../src/models/chatModel.js";
import mongoose from "mongoose";
import {sendMessage,getInbox} from "../../../src/controllers/chatController.js";
import User from "../../../src/models/userModel.js";

//mock chat and user model
jest.mock("../../../src/models/chatModel.js");
jest.mock('../../../src/models/userModel.js');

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

        it('should return 400 if msg not found', async () => {
            req.body.message = null;

            await sendMessage(req,res,mockIO);
            expect(res.status).toHaveBeenCalledWith(400);
            expect(res.send).toHaveBeenCalledWith({message:"Message not found"});
        });

        it('should send 400 if sender or receiver not found', async () => {
           req.body.message = "hi";

           req.body.sender = undefined;
           req.body.receiver = undefined;

           await sendMessage(req,res,mockIO);
           expect(res.status).toHaveBeenCalledWith(400);
           expect(res.send).toHaveBeenCalledWith({message:"Invalid sender or receiver"});

        });

        it('should send 400 if receiver not found in db', async () => {
            req.body.message = "hi";

            //req data ok
            req.body.sender = new mongoose.Types.ObjectId().toString();
            req.body.receiver = new mongoose.Types.ObjectId().toString();

            //retrun no receiver found mock
            User.findById = jest.fn()
                .mockResolvedValueOnce({ _id: req.body.sender }) // sender found
                .mockResolvedValueOnce(null); //no receiver

            await sendMessage(req,res,mockIO);
            expect(res.status).toHaveBeenCalledWith(400);
            expect(res.send).toHaveBeenCalledWith({message:"Invalid receiver"});

        });

        it('should send 400 if sender not found in db', async () => {
            req.body.message = "hi";

            //req data ok
            req.body.sender = new mongoose.Types.ObjectId().toString();
            req.body.receiver = new mongoose.Types.ObjectId().toString();

            //retrun no sender found mock
            User.findById = jest.fn()
                .mockResolvedValueOnce(null) //no sender
                .mockResolvedValueOnce({ _id: req.body.receiver }) // receiver found


            await sendMessage(req,res,mockIO);
            expect(res.status).toHaveBeenCalledWith(400);
            expect(res.send).toHaveBeenCalledWith({message:"Invalid sender"});

        });

        //success
        it('should return 201 when msg sent successfully', async () => {
               req.body.message = "hi";

            //req data ok
            req.body.sender = new mongoose.Types.ObjectId().toString();
            req.body.receiver = new mongoose.Types.ObjectId().toString();

            //mock users found in db
            User.findById = jest.fn()
                .mockResolvedValueOnce({ _id: req.body.sender })
                .mockResolvedValueOnce({_id: req.body.receiver})

            await sendMessage(req,res,mockIO);
            expect(res.status).toHaveBeenCalledWith(201);
            expect(res.send).toHaveBeenCalledWith({message:"Message sent Successfully"});
        });

    });

    describe('getInbox', () => {

        //already checked the no reciver and semder in above

        it('should return 200 and messages if successful', async () => {
            const mockMessages = [
                { sender: 'user123', receiver: 'user456', message: 'Hello' },
            ];

            req.user.id = 'user123';
            req.params.receiver = 'user456';

            Message.find.mockReturnValue({
                sort: jest.fn().mockResolvedValue(mockMessages)
            });

            await getInbox(req, res);

            expect(res.status).toHaveBeenCalledWith(200);
            expect(res.send).toHaveBeenCalledWith({ messages: mockMessages });
        });

        it('should return 400 if inbox fetch fails', async () => {

            req.user.id = 'user123';
            req.params.receiver = 'user456';

            Message.find.mockImplementation(() => {
                throw new Error('DB error');
            });

            await getInbox(req, res);

            expect(res.status).toHaveBeenCalledWith(400);
            expect(res.send).toHaveBeenCalledWith({ message: 'Unable to get inbox' });
        });

    });


});