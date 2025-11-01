import User from '../models/User'
import { InternalServerError, NotFoundError } from '../utils/ApiError'

class UserService {
	async createUser(data: any): Promise<any> {
		try {
			const user = await User.create(data)
			return user
		} catch (error) {
			throw error
		}
	}

	async getAllUsers(): Promise<User[]> {
		try {
			return await User.findAll({
				attributes: { exclude: ['password'] }
			})
		} catch (error) {
			throw new InternalServerError('Failed to fetch users')
		}
	}
	async getUserById(id: number): Promise<User> {
		try {
			const user = await User.findByPk(id, {
				attributes: { exclude: ['password'] }
			})

			if (!user) {
				throw new NotFoundError(`User with id ${id} not found`)
			}

			return user
		} catch (error) {
			if (error instanceof NotFoundError) throw error
			throw new InternalServerError('Failed to fetch user')
		}
	}

	async updateUser(id: number, data: Partial<User>): Promise<User> {
		try {
			const user = await User.findByPk(id)

			if (!user) {
				throw new NotFoundError(`User with id ${id} not found`)
			}

			await user.update(data)
			return user
		} catch (error) {
			if (error instanceof NotFoundError) throw error
			throw new InternalServerError('Failed to update user')
		}
	}

	async deleteUser(id: number): Promise<void> {
		try {
			const result = await User.destroy({ where: { user_id: id } })

			if (result === 0) {
				throw new NotFoundError(`User with id ${id} not found`)
			}
		} catch (error) {
			if (error instanceof NotFoundError) throw error
			throw new InternalServerError('Failed to delete user')
		}
	}
	// optional
	async getUserByEmail(email: string): Promise<User | null> {
		try {
			return await User.findOne({ where: { email } })
		} catch (error) {
			throw new InternalServerError('Failed to fetch user')
		}
	}

	async updateRefreshToken(id: number, refreshToken: string | null): Promise<void> {
		try {
			// await User.update({ refreshToken }, { where: { id } })
		} catch (error) {
			throw new InternalServerError('Failed to update refresh token')
		}
	}
}

export default new UserService()
