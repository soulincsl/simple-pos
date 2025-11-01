// src/app.ts
import express, { Application, Request, Response } from 'express'
import mainRoutes from './routes/index'
import { errorHandler } from './middlewares/errorHandler'
import { notFoundHandler } from './middlewares/notFoundHandler'
import ResponseHandler from './utils/ResponseHandler'

class App {
	public app: Application

	constructor() {
		this.app = express()
		this.initializeMiddlewares()
		this.initializeRoutes()
		this.initializeErrorHandling()
	}

	private initializeMiddlewares(): void {
		this.app.use(express.json())
		this.app.use(express.urlencoded({ extended: true }))
	}

	private initializeRoutes(): void {
		this.app.use('/api/', mainRoutes)
		this.app.get('/health', (req: Request, res: Response) => {
			ResponseHandler.success(res, { status: 'OK' }, 'Server is healthy')
		})
	}

	private initializeErrorHandling(): void {
		this.app.use(notFoundHandler)
		this.app.use(errorHandler)
	}
}

export default new App().app
