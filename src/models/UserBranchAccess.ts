import { DataTypes, Model } from 'sequelize'
import database from '../config/database'

interface UserBranchAccessAttributes {
	access_id?: number
	user_id: number
	branch_id: number
	access_level: string
}

class UserBranchAccess extends Model<UserBranchAccessAttributes> implements UserBranchAccessAttributes {
	public access_id!: number
	public user_id!: number
	public branch_id!: number
	public access_level!: string

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

UserBranchAccess.init(
	{
		access_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},
		branch_id: {
			type: new DataTypes.INTEGER(),
			allowNull: false
		},
		user_id: {
			type: new DataTypes.INTEGER(),
			allowNull: false
		},
		access_level: {
			type: new DataTypes.ENUM('full', 'read_only', 'pos_only'),
			defaultValue: 'full'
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

export default UserBranchAccess
