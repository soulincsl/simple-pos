import { Request, Response, NextFunction } from 'express'
import { ValidationChain, validationResult } from 'express-validator'
import ResponseHandler from '../utils/ResponseHandler'

export const validate = (validations: ValidationChain[]) => {
	return async (req: Request, res: Response, next: NextFunction) => {
		for (let validation of validations) {
			await validation.run(req)
		}
		// check. for errors
		const errors = validationResult(req)
		if (errors.isEmpty()) {
			return next()
		}
		// first index of errors array
		const formattedErrors = errors.array()[0].msg
		ResponseHandler.error(res, 'Validation Error', 400, formattedErrors)
	}
}
