import { getUserById, updateUser, deleteUser } from '../../src/controllers/userController.js';
import User from '../../src/models/userModel.js';
import mongoose from 'mongoose';

// Mock User model
jest.mock('../../src/models/userModel.js');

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
        it('should return 404 if userId param missing', async () => {
            req.params.userId = undefined;

            await getUserById(req, res);

            expect(res.status).toHaveBeenCalledWith(404);
            expect(res.send).toHaveBeenCalledWith({message: 'User Id not found'});
        });

        it('should return 400 if invalid userId format', async () => {
            req.params.userId = 'invalid-id';

            await getUserById(req, res);

            expect(res.status).toHaveBeenCalledWith(400);
            expect(res.send).toHaveBeenCalledWith({message: 'Invalid user ID format'});
        });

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
            req.user.id = new mongoose.Types.ObjectId().toString();
            console.log("req user id: ",req.user.id );
            req.body = {username: 'updated_name'};

            const fakeUser = {_id: req.user.id, email: '1@gmail.com', username: 'updated_name'};

            User.findById.mockResolvedValue({
                select: jest.fn().mockResolvedValue(fakeUser),
            });
            User.findByIdAndUpdate.mockResolvedValue(fakeUser);

            await updateUser(req, res);

            expect(res.status).toHaveBeenCalledWith(200);
            expect(res.send).toHaveBeenCalledWith({
                message: "User updated successfully.",
                user: fakeUser,
            });

        });


    });
});