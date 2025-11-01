import { body } from 'express-validator'

export class AuthValidator {
	static register() {
		return [body('name').trim().notEmpty().withMessage('Name is required'), body('email').trim().notEmpty().withMessage('Email is required').isEmail().withMessage('Email must be valid'), body('password').notEmpty().withMessage('Password is required')]
	}

	static login() {
		return [body('email').trim().notEmpty().withMessage('Email is required').isEmail().withMessage('Email must be valid').normalizeEmail(), body('password').notEmpty().withMessage('Password is required')]
	}
	static refreshToken() {
		return [body('refreshToken').notEmpty().withMessage('Refresh token is required')]
	}
}
