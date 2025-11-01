import jwt from 'jsonwebtoken'
import { BadRequestError, UnauthorizedError } from '../utils/ApiError'
import UserService from './UserService'
import User from '../models/User'
interface TokenPayload {
	id: number
	email: string
}

interface AuthTokens {
	accessToken: string
	refreshToken: string
}

class AuthService {
	private readonly JWT_SECRET = process.env.JWT_SECRET || 'secret'
	private readonly JWT_EXPIRES_IN = 86400
	private readonly JWT_REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || 'refresh-secret'
	private readonly JWT_REFRESH_EXPIRES_IN = 86400

	generateAccessToken(payload: TokenPayload): string {
		return jwt.sign(payload, this.JWT_SECRET, {
			expiresIn: this.JWT_EXPIRES_IN
		})
	}

	generateRefreshToken(payload: TokenPayload): string {
		return jwt.sign(payload, this.JWT_REFRESH_SECRET, {
			expiresIn: this.JWT_REFRESH_EXPIRES_IN
		})
	}

	verifyAccessToken(token: string): TokenPayload {
		try {
			return jwt.verify(token, this.JWT_SECRET) as TokenPayload
		} catch (error) {
			throw new UnauthorizedError('Invalid or expired token')
		}
	}

	verifyRefreshToken(token: string): TokenPayload {
		try {
			return jwt.verify(token, this.JWT_REFRESH_SECRET) as TokenPayload
		} catch (error) {
			throw new UnauthorizedError('Invalid or expired token')
		}
	}

	async register(data: User): Promise<{ user: User; tokens: AuthTokens }> {
		const existingUser = await UserService.getUserByEmail(data.email)
		if (existingUser) {
			throw new BadRequestError('Email already exist')
		}

		const user = await UserService.createUser(data)
		const tokens = this.generateTokens({ id: user.user_id, email: user.email })

		// Save refresh token
		await UserService.updateRefreshToken(user.user_id, tokens.refreshToken)
		return { user, tokens }
	}

	async login(data: User): Promise<{ user: User; tokens: AuthTokens }> {
		const user = await UserService.getUserByEmail(data.email)
		if (!user) {
			throw new UnauthorizedError('Invalid email or password')
		}

		const isPasswordValid = await user.comparePassword(data.password)
		if (!isPasswordValid) {
			throw new UnauthorizedError('Invalid email or password')
		}

		const tokens = this.generateTokens({ id: user.user_id, email: user.email })

		// Save refresh token
		await UserService.updateRefreshToken(user.user_id, tokens.refreshToken)

		return { user, tokens }
	}

	async refreshAccessToken(refreshToken: string): Promise<AuthTokens> {
		const payload = this.verifyRefreshToken(refreshToken)
		const user = await UserService.getUserById(payload.id)
		if (!user || user.refreshToken !== refreshToken) {
			throw new UnauthorizedError('Invalid refresh token')
		}

		const tokens = this.generateTokens({ id: user.user_id, email: user.email })
		// Update refresh token
		await UserService.updateRefreshToken(user.user_id, tokens.refreshToken)
		return tokens
	}

	async logout(userId: number): Promise<void> {
		await UserService.updateRefreshToken(userId, null)
	}

	private generateTokens(payload: TokenPayload): AuthTokens {
		return {
			accessToken: this.generateAccessToken(payload),
			refreshToken: this.generateRefreshToken(payload)
		}
	}
}

export default new AuthService()
