import { Sequelize } from 'sequelize'
import dotenv from 'dotenv'
// const sequelize = new Sequelize('appdb', 'appuser', 'StrongP@ssw0rd', {
// 	host: 'localhost', // or your PostgreSQL host
// 	dialect: 'postgres',
// 	logging: false // Set to true for logging SQL queries
// })

// export default sequelize

dotenv.config()

class Database {
	public sequelize: Sequelize

	constructor() {
		this.sequelize = new Sequelize(process.env.DB_NAME || 'appdb', process.env.DB_USER || 'appuser', process.env.DB_PASSWORD || 'StrongP@ssw0rd', {
			host: process.env.DB_HOST || 'localhost',
			dialect: 'postgres',
			pool: {
				max: 5,
				min: 0,
				acquire: 30000,
				idle: 10000
			},
			logging: process.env.NODE_ENV === 'development' ? console.log : false
		})
	}

	async connect(): Promise<void> {
		try {
			await this.sequelize.authenticate()
			console.log('Database connection has been established successfully.')
			await this.sequelize.sync({ alter: process.env.NODE_ENV === 'development' }) // This will create tables if they don't exist
			console.log('Database synchronized.')
		} catch (error) {
			console.error('Unable to connect to the database:', error)
			throw error
		}
	}

	async disconnect(): Promise<void> {
		await this.sequelize.close()
		console.log('Database connection closed.')
	}
}

export default new Database()
