import {getUserById, updateUser, deleteUser, checkUserId} from '../../../src/controllers/userController.js';
import User from '../../../src/models/userModel.js';
import mongoose from 'mongoose';

// Mock User model
jest.mock('../../../src/models/userModel.js');

describe('User Controller', () => {
    let req, res;

    beforeEach(() => {
        req = {params: {}, body: {}, user: {}};
        res = {
            status: jest.fn().mockReturnThis(),
            send: jest.fn().mockReturnThis(),
            json: jest.fn().mockReturnThis(),
        };
    });

    describe('getUserById', () => {

        it('should return 404 if user not found', async () => {
            req.params.userId = new mongoose.Types.ObjectId().toString();

            User.findById.mockReturnValue({
                select: jest.fn().mockResolvedValue(null),
            });

            await getUserById(req, res);

            expect(User.findById).toHaveBeenCalledWith(req.params.userId);
            expect(res.status).toHaveBeenCalledWith(404);
            expect(res.send).toHaveBeenCalledWith({message: 'User does not exist'});
        });

        it('should return 200 and user data if found', async () => {
            const fakeUser = {_id: '687d0a5be05a4ae52d4eb9ba', username: 'fake_user', email: 'fake@gmail.com'};
            req.params.userId = '687d0a5be05a4ae52d4eb9ba';

            User.findById.mockReturnValue({
                select: jest.fn().mockResolvedValue(fakeUser),
            });

            await getUserById(req, res);

            expect(res.status).toHaveBeenCalledWith(200);
            expect(res.json).toHaveBeenCalledWith(fakeUser);
        });

        it('should handle errors gracefully', async () => {
            req.params.userId = '507f191e810c19729de860ea';

            User.findById.mockReturnValue({
                select: jest.fn().mockRejectedValue(new Error('DB failed')),
            });

            await getUserById(req, res);

            expect(res.status).toHaveBeenCalledWith(404);
            expect(res.send).toHaveBeenCalledWith({message: 'Error occured while retrieving user'});
        });
    });


// update user tests
    describe('updateUser', () => {

        it('should return 200 for a successful update', async () => {
            //sample id in correct format
            req.user.id = new mongoose.Types.ObjectId().toString();

            //new data to update
            req.body = {username: 'updated_name1'};

            //expect after update
            const updatedUser = {_id: req.user.id, email: '1@gmail.com', username: 'updated_name'};

            User.findByIdAndUpdate.mockResolvedValue(updatedUser);

            await updateUser(req, res);

            expect(res.status).toHaveBeenCalledWith(200);
            expect(res.send).toHaveBeenCalledWith({
                message: "User updated successfully.",
                user: updatedUser,
            });
            const sentResponse = res.send.mock.calls[0][0];
            expect(sentResponse.user.username).toEqual('updated_name');

        });

        it('should return 404 if user not found', async () => {
            //mock user with this new id
           req.user.id = new mongoose.Types.ObjectId().toString();

            User.findByIdAndUpdate.mockResolvedValue(null);  // mock user not found

            await updateUser(req, res);

            expect(res.status).toHaveBeenCalledWith(404);
            expect(res.send).toHaveBeenCalledWith({message: 'User does not exist'});
        });

    });


    //delete tests
    describe('deleteUser', () => {

        it('should return 200 for a successful delete', async () => {
            //correct format id
            req.user.id = new mongoose.Types.ObjectId().toString();

            //create a mock user for this id to delete when func called
            const existingUser = {_id: req.user.id,username: 'current_name'};

            //do operation on existing user
            User.findByIdAndDelete.mockResolvedValue(existingUser);

            await deleteUser(req, res);

            expect(res.status).toHaveBeenCalledWith(200);
            expect(res.send).toHaveBeenCalledWith({message: 'User deleted successfully.'});

        });

        it('should return 404 if user not found', async () => {

            //no mock user for this id
            req.user.id = new mongoose.Types.ObjectId().toString();

            User.findByIdAndDelete.mockResolvedValue(null); //no user found mock

            await deleteUser(req, res);

            expect(res.status).toHaveBeenCalledWith(404);
            expect(res.send).toHaveBeenCalledWith({message: 'User not found'});

        });

    });

    //check id tests
    describe('checkUserId',()=>{
       it('should return 404 for user id not found', () => {
          req.user.id = null;

          checkUserId(req, res);
          expect(res.status).toHaveBeenCalledWith(404);
          expect(res.send).toHaveBeenCalledWith({message: 'User Id not found'});

       });

       it('should return 400 if invalid userId format', () => {
           req.user.id = '1';
           checkUserId(req, res);
           expect(res.status).toHaveBeenCalledWith(400);
           expect(res.send).toHaveBeenCalledWith({message: 'Invalid user ID format'});
       });

    });

});