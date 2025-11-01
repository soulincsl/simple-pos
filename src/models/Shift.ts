import { DataTypes, Model } from 'sequelize'
import database from '../config/database'

interface ShiftAttributes {
	shift_id?: number
	branch_id: number
	use_id: string
	device_type: 'web' | 'mobile_ios' | 'mobile_android' | 'pos'
	device_id: string
	expires_at: string
	is_active: string
}

class Shift extends Model<ShiftAttributes> implements ShiftAttributes {
	public shift_id!: number
	public branch_id!: number
	public use_id!: string
	public device_type!: 'web' | 'mobile_ios' | 'mobile_android' | 'pos'
	public device_id!: string
	public expires_at!: string
	public is_active!: string

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

Shift.init(
	{
		shift_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},

		branch_id: {
			type: new DataTypes.INTEGER(),
			allowNull: false
		},
		use_id: {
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

export default Shift
