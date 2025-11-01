import { Request, Response } from 'express'
import { asyncHandler } from '../middlewares/asyncHandler'
import ResponseHandler from '../utils/ResponseHandler'

class StoreController {
	create = asyncHandler(async (req: Request, res: Response) => {
		ResponseHandler.success(res, { data: 'Fetched successfully' })
	})
	getStoreById = asyncHandler(async (req: Request, res: Response) => {
		ResponseHandler.success(res, { data: 'Fetched successfully' })
	})
}

export default new StoreController()
