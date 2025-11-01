import app from './app'
import database from './config/database'
import dotenv from 'dotenv'

dotenv.config()

const PORT = process.env.PORT || 4000

async function startServer() {
	try {
		await database.connect()

		app.listen(PORT, () => {
			console.log(`Server is running on port ${PORT}`)
			console.log(`Environment: ${process.env.NODE_ENV}`)
		})
	} catch (error) {
		console.error('Failed to start server:', error)
		process.exit(1)
	}
}

startServer()

process.on('SIGTERM', async () => {
	console.log('SIGTERM signal received: closing HTTP server')
	await database.disconnect()
	process.exit(0)
})
