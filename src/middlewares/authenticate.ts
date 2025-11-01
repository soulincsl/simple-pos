import { Request, Response, NextFunction } from 'express'
import { UnauthorizedError } from '../utils/ApiError'
import UserService from '../services/UserService'
import AuthService from '../services/AuthService'

export const authenticate = async (req: Request, res: Response, next: NextFunction) => {
	try {
		const authHeader = req.headers.authorization

		if (!authHeader || !authHeader.startsWith('Bearer ')) {
			throw new UnauthorizedError('No token provided')
		}
		const token = authHeader.split(' ')[1]
		const payload = AuthService.verifyAccessToken(token)
		const user = await UserService.getUserById(payload.id)
		;(req as any).user = user
		next()
	} catch (error) {
		next(error)
	}
}
