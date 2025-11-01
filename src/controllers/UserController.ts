import { Request, Response } from 'express'
import { asyncHandler } from '../middlewares/asyncHandler'
import ResponseHandler from '../utils/ResponseHandler'
import UserService from '../services/UserService'

class UserController {
	create = asyncHandler(async (req: Request, res: Response) => {
		const user = await UserService.createUser(req.body)
		ResponseHandler.created(res, user, 'User created successfully')
	})
	getAllUsers = asyncHandler(async (req: Request, res: Response) => {
		const users = await UserService.getAllUsers()
		ResponseHandler.success(res, users, 'Users fetched successfully')
	})
	getUserById = asyncHandler(async (req: Request, res: Response) => {
		const user = await UserService.getUserById(Number(req.params.id))
		ResponseHandler.success(res, user, 'User fetched successfully')
	})
}

export default new UserController()
