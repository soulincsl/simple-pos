export class ApiError extends Error {
	public statusCode: number
	public isOperational: boolean

	constructor(statusCode: number, message: string, isOperational = true) {
		super(message)
		this.statusCode = statusCode
		this.isOperational = isOperational
		Error.captureStackTrace(this, this.constructor)
	}
}

export class BadRequestError extends ApiError {
	constructor(message = 'Bad Request') {
		super(400, message)
	}
}

export class NotFoundError extends ApiError {
	constructor(message = 'Not Found') {
		super(404, message)
	}
}
export class ValidationError extends ApiError {
	constructor(message = 'Validation failed') {
		super(422, message)
	}
}

export class InternalServerError extends ApiError {
	constructor(message = 'Internal Server Error') {
		super(500, message)
	}
}

export class UnauthorizedError extends ApiError {
	constructor(message = 'Unauthorized') {
		super(401, message)
	}
}
