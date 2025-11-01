import { Request, Response, NextFunction } from 'express'
import { ApiError } from '../utils/ApiError'
import ResponseHandler from '../utils/ResponseHandler'
export const errorHandler = (err: Error | ApiError, req: Request, res: Response, next: NextFunction): void => {
	if (err instanceof ApiError) {
		ResponseHandler.error(res, err.message, err.statusCode)
		return
	}

	// Sequelize validation errors
	if (err.name === 'SequelizeValidationError') {
		const errors = (err as any).errors.map((e: any) => ({
			field: e.path,
			message: e.message
		}))
		ResponseHandler.error(res, 'Validation failed', 422, errors[0]?.message)
		return
	}

	// Sequelize unique constraint errors
	if (err.name === 'SequelizeUniqueConstraintError') {
		ResponseHandler.error(res, 'Resource already exists', 409)
		return
	}

	// Sequelize database errors
	if (err.name === 'SequelizeDatabaseError') {
		ResponseHandler.error(res, 'Database error occurred', 500)
		return
	}

	// Default error
	console.error('Unhandled error:', err)
	ResponseHandler.error(res, process.env.NODE_ENV === 'development' ? err.message : 'Internal server error', 500)
}
