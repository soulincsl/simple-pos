import { DataTypes, Model } from 'sequelize'
import database from '../config/database'

interface ApiTokenAttributes {
	token_id?: number
	user_id: number
	token: string
	device_type: 'web' | 'mobile_ios' | 'mobile_android' | 'pos'
	device_id: string
	expires_at: string
	is_active: string
}

class ApiToken extends Model<ApiTokenAttributes> implements ApiTokenAttributes {
	public token_id!: number
	public user_id!: number
	public token!: string
	public device_type!: 'web' | 'mobile_ios' | 'mobile_android' | 'pos'
	public device_id!: string
	public expires_at!: string
	public is_active!: string

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

ApiToken.init(
	{
		token_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},

		user_id: {
			type: new DataTypes.INTEGER(),
			allowNull: false
		},
		token: {
			type: new DataTypes.TEXT(),
			allowNull: false
		},
		device_type: {
			type: new DataTypes.ENUM('web', 'mobile_ios', 'mobile_android', 'pos'),
			defaultValue: 'web'
		},
		device_id: {
			type: new DataTypes.STRING(255)
		},
		expires_at: {
			type: new DataTypes.DATE()
		},
		is_active: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: true
		}
	},
	{
		tableName: 'user_branch_access',
		sequelize: database.sequelize,
		timestamps: true,
		createdAt: 'created_at',
		updatedAt: 'updated_at'
	}
)

export default ApiToken
