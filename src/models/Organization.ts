import { DataTypes, Model } from 'sequelize'
import database from '../config/database'

interface OrganizationAttributes {
	organization_id?: number
	organization_name: string
	slug: string
	business_type?: 'restaurant' | 'cafe'
	plan_type?: 'free' | 'basic' | 'pro' | 'enterprise'
	max_branches?: number
	max_users?: number
	max_items?: number
	plan_expires_at?: Date
	features_enabled: any
	logo_url?: number
	is_active: boolean
}

class Organization extends Model<OrganizationAttributes> implements OrganizationAttributes {
	public organization_id!: number
	public organization_name!: string
	public slug!: string
	public business_type!: 'restaurant' | 'cafe'
	public plan_type!: 'free' | 'basic' | 'pro' | 'enterprise'
	public max_branches!: number
	public max_users!: number
	public max_items!: number
	public plan_expires_at!: Date
	public features_enabled!: any
	public logo_url!: number
	public is_active!: boolean

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

Organization.init(
	{
		organization_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},
		organization_name: {
			type: new DataTypes.STRING(128),
			allowNull: false
		},
		slug: {
			type: new DataTypes.STRING(128),
			allowNull: false,
			unique: true
		},
		business_type: {
			type: new DataTypes.ENUM('restaurant', 'cafe'),
			defaultValue: 'restaurant'
		},
		plan_type: {
			type: new DataTypes.ENUM('free', 'basic'),
			defaultValue: 'free'
		},
		max_branches: {
			type: new DataTypes.SMALLINT(),
			defaultValue: 1
		},
		max_users: {
			type: new DataTypes.SMALLINT(),
			defaultValue: 1
		},
		max_items: {
			type: new DataTypes.SMALLINT(),
			defaultValue: 100
		},
		plan_expires_at: {
			type: new DataTypes.DATE()
		},
		features_enabled: {
			type: new DataTypes.JSONB()
		},
		logo_url: {
			type: new DataTypes.TEXT()
		},
		is_active: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: true
		}
	},
	{
		tableName: 'organization',
		sequelize: database.sequelize,
		timestamps: true,
		createdAt: 'created_at',
		updatedAt: 'updated_at'
	}
)

export default Organization
