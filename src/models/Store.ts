import { DataTypes, Model } from 'sequelize'
import database from '../config/database'

interface StoreAttributes {
	config_id?: number
	store_name: string
	slug: string
	address: string
	phone: string
	email?: string
	website_url?: string
	tax_rate?: number
	currency_code?: string
	receipt_footer?: string
	logo_url?: string
	banner_url?: string
	timezone?: string
	online_store_enabled?: boolean
	min_order_amount?: number
	delivery_enabled?: boolean
	pickup_enabled?: boolean
	delivery_fee?: number
	free_delivery_threshold?: number
	business_hours?: object
	facebook_url?: string
	instagram_url?: string
	api_enabled?: boolean
	webhook_url?: string
}

class Store extends Model<StoreAttributes> implements StoreAttributes {
	public config_id!: number
	public store_name!: string
	public slug!: string
	public address!: string
	public phone!: string
	public email!: string
	public website_url!: string
	public tax_rate!: number
	public currency_code!: string
	public receipt_footer!: string
	public logo_url!: string
	public banner_url!: string
	public timezone!: string
	public online_store_enabled!: boolean
	public min_order_amount!: number
	public delivery_enabled!: boolean
	public pickup_enabled!: boolean
	public delivery_fee!: number
	public free_delivery_threshold!: number
	public business_hours!: object
	public facebook_url!: string
	public instagram_url!: string
	public api_enabled!: boolean
	public webhook_url!: string

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

Store.init(
	{
		config_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},
		store_name: {
			type: new DataTypes.STRING(128),
			allowNull: false
		},
		slug: {
			type: new DataTypes.STRING(128),
			allowNull: false,
			unique: true
		},
		address: {
			type: new DataTypes.STRING(256),
			allowNull: false
		},
		phone: {
			type: new DataTypes.STRING(32),
			allowNull: false
		},
		email: {
			type: new DataTypes.STRING(128),
			allowNull: false,
			unique: true
		},
		website_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		tax_rate: {
			type: DataTypes.FLOAT,
			allowNull: true
		},
		currency_code: {
			type: new DataTypes.STRING(8),
			allowNull: true
		},
		receipt_footer: {
			type: new DataTypes.STRING(512),
			allowNull: true
		},
		logo_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		banner_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		timezone: {
			type: new DataTypes.STRING(64),
			allowNull: true
		},
		online_store_enabled: {
			type: DataTypes.BOOLEAN,
			defaultValue: false
		},
		min_order_amount: {
			type: DataTypes.FLOAT,
			allowNull: true
		},
		delivery_enabled: {
			type: DataTypes.BOOLEAN,
			defaultValue: false
		},
		pickup_enabled: {
			type: DataTypes.BOOLEAN,
			defaultValue: false
		},
		delivery_fee: {
			type: DataTypes.FLOAT,
			allowNull: true
		},
		free_delivery_threshold: {
			type: DataTypes.FLOAT,
			allowNull: true
		},
		business_hours: {
			type: DataTypes.JSON,
			allowNull: true
		},
		facebook_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		instagram_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		api_enabled: {
			type: DataTypes.BOOLEAN,
			defaultValue: false
		},
		webhook_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		}
	},
	{
		tableName: 'store_configs',
		sequelize: database.sequelize,
		timestamps: true,
		createdAt: 'created_at',
		updatedAt: 'updated_at'
	}
)

export default Store
