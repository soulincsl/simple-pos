import { body, param } from 'express-validator'

export class UserValidator {
	static createUser() {
		return [body('username').isString().withMessage('Username must be a string').isLength({ min: 3 }).withMessage('Username must be at least 3 characters long'), body('email').isEmail().withMessage('Invalid email address'), body('password').isLength({ min: 6 }).withMessage('Password must be at least 6 characters long')]
	}
	static getUserById() {
		return [param('id').notEmpty().withMessage('User ID is required').isInt({ min: 1 }).withMessage('User ID must be a positive integer')]
	}
}
