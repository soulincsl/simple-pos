import { authenticate } from './../middlewares/authenticate'
import { Router } from 'express'
import UserController from '../controllers/UserController'
import { UserValidator } from '../validators/userValidator'
import { validate } from '../middlewares/validate'

class UserRoutes {
	public router: Router

	constructor() {
		this.router = Router()
		this.initializeRoutes()
	}

	private initializeRoutes() {
		// Protect all routes under /api/users
		this.router.use(authenticate)

		this.router.post('/', UserController.create)
		this.router.get('/:id', UserValidator.getUserById(), validate(UserValidator.getUserById()), UserController.getUserById)
		this.router.get('/', UserController.getAllUsers)
	}
}

export default new UserRoutes().router
