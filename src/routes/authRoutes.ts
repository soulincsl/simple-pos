import { Router } from 'express'
import AuthController from '../controllers/AuthController'
import { AuthValidator } from '../validators/authValidator'
import { validate } from '../middlewares/validate'
import { authenticate } from '../middlewares/authenticate'

class AuthRoutes {
	public router: Router
	constructor() {
		this.router = Router()
		this.initializeRoutes()
	}
	private initializeRoutes(): void {
		this.router.post('/register', AuthValidator.register(), validate(AuthValidator.register()), AuthController.register)
		this.router.post('/login', AuthValidator.login(), validate(AuthValidator.login()), AuthController.login)
		this.router.post('/refresh-token', AuthValidator.refreshToken(), validate(AuthValidator.refreshToken()), AuthController.refreshToken)
		this.router.post('/logout', authenticate, AuthController.logout)
	}
}

export default new AuthRoutes().router
