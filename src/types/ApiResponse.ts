interface ApiResponse<T> {
	success: boolean
	message?: string
	data: T
	error?: string
	timestamp?: string
}

export { ApiResponse }
