import { Request, Response } from 'express'
import { asyncHandler } from '../middlewares/asyncHandler'
import AuthService from '../services/AuthService'
import ResponseHandler from '../utils/ResponseHandler'

class AuthController {
	register = asyncHandler(async (req: Request, res: Response) => {
		const { user, tokens } = await AuthService.register(req.body)
		ResponseHandler.created(res, { user, ...tokens })
	})

	login = asyncHandler(async (req: Request, res: Response) => {
		const { user, tokens } = await AuthService.login(req.body)
		ResponseHandler.created(res, { user, ...tokens })
	})

	refreshToken = asyncHandler(async (req: Request, res: Response) => {
		const { refresh_token } = req.body
		const tokens = await AuthService.refreshAccessToken(refresh_token)

		ResponseHandler.success(res, tokens)
	})

	logout = asyncHandler(async (req: Request, res: Response) => {
		const userId = (req as any).user.id
		await AuthService.logout(userId)
		ResponseHandler.success(res, null)
	})

	getProfile = asyncHandler(async (req: Request, res: Response) => {
		const user = (req as any).user
		ResponseHandler.success(res, user)
	})
}

export default new AuthController()
