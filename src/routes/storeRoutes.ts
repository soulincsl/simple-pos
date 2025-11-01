import { Router } from 'express'
import StoreController from '../controllers/StoreController'

class StoreRoutes {
	public router: Router

	constructor() {
		this.router = Router()
		this.initializeRoutes()
	}

	private initializeRoutes(): void {
		this.router.get('/', StoreController.create)
	}
}

export default new StoreRoutes().router
