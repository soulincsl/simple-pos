import { DataTypes, Model } from 'sequelize'
import bcrypt from 'bcrypt'
import database from '../config/database'

interface UserAttributes {
	user_id?: number
	organization_id: number
	username: string
	email: string
	password?: string
	refresh_token?: string
	full_name?: string
	phone: string
	pin_code?: string
	role: string
	default_branch_id: number
	commission_rate: number
	avatar_url: string
	is_active?: boolean
	email_verified?: boolean
	phone_verified?: boolean
	last_login?: Date
	failed_login_attempts?: number
	locked_until?: Date
}

class User extends Model<UserAttributes> implements UserAttributes {
	public user_id!: number
	public organization_id!: number
	public username!: string
	public email!: string
	public password!: string
	public refresh_token?: string
	public full_name!: string
	public phone!: string
	public pin_code!: string
	public role!: string
	public default_branch_id!: number
	public commission_rate!: number
	public avatar_url!: string
	public is_active!: boolean
	public email_verified!: boolean
	public phone_verified!: boolean
	public last_login!: Date
	public failed_login_attempts!: number
	public locked_until!: Date

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date

	public async comparePassword(candidatePassword: string): Promise<boolean> {
		return await bcrypt.compare(candidatePassword, this.password)
	}

	// Remove password from JSON output
	public toJSON(): object {
		const values = { ...this.get() }
		delete values.password
		delete values.refresh_token
		return values
	}
}

User.init(
	{
		user_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},
		organization_id: {
			type: new DataTypes.INTEGER(),
			allowNull: false
		},
		username: {
			type: new DataTypes.STRING(128),
			allowNull: false
		},
		refresh_token: {
			type: new DataTypes.STRING(256)
		},
		email: {
			type: new DataTypes.STRING(128),
			allowNull: false,
			unique: true
		},
		password: {
			type: new DataTypes.STRING(256),
			allowNull: false
		},
		full_name: {
			type: new DataTypes.STRING(128),
			allowNull: true
		},
		phone: {
			type: new DataTypes.STRING(32),
			allowNull: false
		},
		pin_code: {
			type: new DataTypes.STRING(16),
			allowNull: true
		},
		role: {
			type: DataTypes.ENUM('owner', 'manager', 'cashier', 'customer'),
			allowNull: false
		},
		default_branch_id: {
			type: DataTypes.DECIMAL(5, 2),
			allowNull: false,
			defaultValue: 0.0
		},
		commission_rate: {
			type: DataTypes.DECIMAL(5, 2),
			allowNull: false,
			defaultValue: 0.0
		},
		avatar_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		is_active: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: true
		},
		email_verified: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: false
		},
		phone_verified: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: false
		},
		last_login: {
			type: DataTypes.DATE,
			allowNull: true
		},
		failed_login_attempts: {
			type: DataTypes.INTEGER,
			allowNull: false,
			defaultValue: 0
		},
		locked_until: {
			type: DataTypes.DATE,
			allowNull: true
		}
	},
	{
		tableName: 'users',
		sequelize: database.sequelize,
		timestamps: true,
		createdAt: 'created_at',
		updatedAt: 'updated_at',
		hooks: {
			beforeCreate: async (user: User) => {
				if (user.password) {
					const salt = await bcrypt.genSalt(10)
					user.password = await bcrypt.hash(user.password, salt)
				}
			},
			beforeUpdate: async (user: User) => {
				if (user.changed('password')) {
					const salt = await bcrypt.genSalt(10)
					user.password = await bcrypt.hash(user.password, salt)
				}
			}
		}
	}
)

export default User
