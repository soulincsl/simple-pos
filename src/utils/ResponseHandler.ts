import { Response } from 'express'
import { ApiResponse } from '../types/ApiResponse'
class ResponseHandler {
	success<T>(res: Response, data: T, message = 'Success', statusCode: number = 200): void {
		const response: ApiResponse<T> = {
			success: true,
			message,
			data,
			timestamp: new Date().toISOString()
		}
		res.status(statusCode).json(response)
	}

	created<T>(res: Response, data: T, message = 'Resource created successfully'): void {
		this.success(res, data, message, 201)
	}

	error<T>(res: Response, data: T, statusCode: number = 500, message = 'Error', error?: string): void {
		const response: ApiResponse<T> = {
			success: false,
			message,
			data,
			error,
			timestamp: new Date().toISOString()
		}
		res.status(statusCode).json(response)
	}
}

export default new ResponseHandler()
