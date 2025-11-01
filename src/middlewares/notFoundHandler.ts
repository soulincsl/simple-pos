import { Request, Response, NextFunction } from 'express'
import { NotFoundError } from '../utils/ApiError'

export const notFoundHandler = (req: Request, res: Response, next: NextFunction): void => {
	next(new NotFoundError(`Route ${req.originalUrl} not found`))
}
