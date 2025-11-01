import { Router } from 'express'
import userRoutes from './userRoutes'
import storeRoutes from './storeRoutes'

class MainRoutes {
	public router: Router

	constructor() {
		this.router = Router()
		this.initializeRoutes()
	}

	private initializeRoutes() {
		this.router.use('/users', userRoutes)
		this.router.use('/stores', storeRoutes)
	}
}

export default new MainRoutes().router
