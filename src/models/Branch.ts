import { DataTypes, Model } from 'sequelize'
import database from '../config/database'
import Organization from './Organization'

interface BranchAttributes {
	branch_id?: number
	organization_id: number
	branch_name: string
	branch_code: string
	slug: string
	address: string
	city: string
	phone: string
	latitude: number
	longitude: number
	tax_rate: number
	currency_code: 'KIP'
	max_users: number
	current_users_count: number
	accepts_walk_in: boolean
	accepts_reservations: boolean
	accepts_online_orders: boolean
	offers_delivery: boolean
	offers_pickup: boolean
	delivery_fee: number
	delivery_radius_km: number
	min_order_amount: number
	business_hours: any
	is_active: boolean
}

class Branch extends Model<BranchAttributes> implements BranchAttributes {
	public branch_id!: number
	public organization_id!: number
	public branch_code!: string
	public branch_name!: string
	public slug!: string
	public address!: string
	public city!: string
	public phone!: string
	public latitude!: number
	public longitude!: number
	public tax_rate!: number
	public currency_code!: 'KIP'
	public max_users!: number
	public current_users_count!: number
	public accepts_walk_in!: boolean
	public accepts_reservations!: boolean
	public accepts_online_orders!: boolean
	public offers_delivery!: boolean
	public offers_pickup!: boolean
	public delivery_fee!: number
	public delivery_radius_km!: number
	public min_order_amount!: number
	public business_hours: any
	public is_active!: boolean

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

Branch.init(
	{
		branch_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},
		organization_id: {
			type: DataTypes.INTEGER,
			allowNull: false
		},
		branch_code: {
			type: new DataTypes.STRING(20),
			allowNull: false,
			unique: true
		},
		branch_name: {
			type: new DataTypes.STRING(128),
			allowNull: false
		},
		slug: {
			type: new DataTypes.STRING(128),
			allowNull: false,
			unique: true
		},
		address: {
			type: new DataTypes.TEXT()
		},
		city: {
			type: new DataTypes.STRING(100)
		},
		phone: {
			type: new DataTypes.STRING(20)
		},
		latitude: {
			type: new DataTypes.DECIMAL(10, 8)
		},
		longitude: {
			type: new DataTypes.DECIMAL(10, 8)
		},
		tax_rate: {
			type: new DataTypes.DECIMAL(5, 4),
			defaultValue: 0.0
		},
		currency_code: {
			type: new DataTypes.ENUM('KIP'),
			defaultValue: 'KIP'
		},
		max_users: {
			type: new DataTypes.SMALLINT(),
			defaultValue: 1
		},
		current_users_count: {
			type: new DataTypes.SMALLINT(),
			defaultValue: 1
		},
		accepts_walk_in: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: true
		},
		accepts_reservations: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: false
		},
		accepts_online_orders: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: false
		},
		offers_delivery: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: false
		},
		offers_pickup: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: true
		},
		delivery_fee: {
			type: new DataTypes.DECIMAL(10, 2),
			defaultValue: 0.0
		},
		delivery_radius_km: {
			type: new DataTypes.DECIMAL(10, 2)
		},
		min_order_amount: {
			type: new DataTypes.DECIMAL(10, 2),
			defaultValue: 0.0
		},
		business_hours: {
			type: new DataTypes.JSONB()
		},
		is_active: {
			type: new DataTypes.BOOLEAN(),
			defaultValue: true
		}
	},
	{
		tableName: 'branches',
		sequelize: database.sequelize,
		timestamps: true,
		createdAt: 'created_at',
		updatedAt: 'updated_at'
	}
)

Branch.belongsTo(Organization, {
	foreignKey: 'organization_id',
	targetKey: 'organization_id',
	onDelete: 'CASCADE',
	as: 'Organization'
})

export default Branch
