import { DataTypes, Model } from 'sequelize'
import database from '../config/database'

interface ProductAttributes {
	product_id?: number
	barcode?: string
	sku: string
	slug: string
	product_name: string
	description?: string
	category_id?: number
	cost_price: number
	selling_price: number
	compare_at_price?: number
	wholesale_price?: number
	unit_of_measure: string
	weight?: number
	dimensions?: string
	track_inventory: boolean
	current_stock: number
	min_stock_level?: number
	max_stock_level?: number
	allow_backorder: boolean
	brand: string
	manufacturer?: string
	supplier_name: string
	supplier_code: string
	origin_country?: string
	location_code: string
	age_restricted: boolean
	min_age: number
	tax_rate: number
	tax_class: string
	images: string[]
	video_url: string
	has_variants: boolean
	variant_options?: object
	quick_sale: boolean
	quick_sale_position?: number
	quick_sale_color?: string
	meta_title?: string
	meta_description?: string
	meta_keywords?: string
	is_active?: boolean
	published_at?: Date
}

class Product extends Model<ProductAttributes> implements ProductAttributes {
	public product_id!: number
	public barcode!: string
	public sku!: string
	public slug!: string
	public product_name!: string
	public description!: string
	public category_id!: number
	public cost_price!: number
	public selling_price!: number
	public compare_at_price!: number
	public wholesale_price!: number
	public unit_of_measure!: string
	public weight!: number
	public dimensions!: string
	public track_inventory!: boolean
	public current_stock!: number
	public min_stock_level!: number
	public max_stock_level!: number
	public allow_backorder!: boolean
	public brand!: string
	public manufacturer!: string
	public supplier_name!: string
	public supplier_code!: string
	public origin_country!: string
	public location_code!: string
	public age_restricted!: boolean
	public min_age!: number
	public tax_rate!: number
	public tax_class!: string
	public images!: string[]
	public video_url!: string
	public has_variants!: boolean
	public variant_options!: object
	public quick_sale!: boolean
	public quick_sale_position!: number
	public quick_sale_color!: string
	public meta_title!: string
	public meta_description!: string
	public meta_keywords!: string
	public is_active!: boolean
	public published_at!: Date

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

Product.init(
	{
		product_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},
		barcode: {
			type: new DataTypes.STRING(64),
			allowNull: true,
			unique: true
		},
		sku: {
			type: new DataTypes.STRING(64),
			allowNull: false,
			unique: true
		},
		slug: {
			type: new DataTypes.STRING(128),
			allowNull: false,
			unique: true
		},
		product_name: {
			type: new DataTypes.STRING(128),
			allowNull: false
		},
		description: {
			type: new DataTypes.TEXT(),
			allowNull: true
		},
		category_id: {
			type: DataTypes.INTEGER,
			allowNull: true
		},
		cost_price: {
			type: DataTypes.FLOAT,
			allowNull: false
		},
		selling_price: {
			type: DataTypes.FLOAT,
			allowNull: false
		},
		compare_at_price: {
			type: DataTypes.FLOAT,
			allowNull: true
		},
		wholesale_price: {
			type: DataTypes.FLOAT,
			allowNull: true
		},
		unit_of_measure: {
			type: new DataTypes.STRING(32),
			allowNull: false
		},
		weight: {
			type: DataTypes.FLOAT,
			allowNull: true
		},
		dimensions: {
			type: new DataTypes.STRING(64),
			allowNull: true
		},
		track_inventory: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: true
		},
		current_stock: {
			type: DataTypes.INTEGER,
			allowNull: false,
			defaultValue: 0
		},
		min_stock_level: {
			type: DataTypes.INTEGER,
			allowNull: true
		},
		max_stock_level: {
			type: DataTypes.INTEGER,
			allowNull: true
		},
		allow_backorder: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: false
		},
		brand: {
			type: new DataTypes.STRING(64),
			allowNull: false
		},
		manufacturer: {
			type: new DataTypes.STRING(64),
			allowNull: true
		},
		supplier_name: {
			type: new DataTypes.STRING(128),
			allowNull: false
		},
		supplier_code: {
			type: new DataTypes.STRING(64),
			allowNull: false
		},
		origin_country: {
			type: new DataTypes.STRING(64),
			allowNull: true
		},
		location_code: {
			type: new DataTypes.STRING(64),
			allowNull: false
		},
		age_restricted: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: false
		},
		min_age: {
			type: DataTypes.INTEGER,
			allowNull: false,
			defaultValue: 0
		},
		tax_rate: {
			type: DataTypes.FLOAT,
			allowNull: false,
			defaultValue: 0.0
		},
		tax_class: {
			type: new DataTypes.STRING(64),
			allowNull: false
		},
		images: {
			type: DataTypes.ARRAY(DataTypes.STRING),
			allowNull: false,
			defaultValue: []
		},
		video_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		has_variants: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: false
		},
		variant_options: {
			type: DataTypes.JSONB,
			allowNull: true
		},
		quick_sale: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: false
		},
		quick_sale_position: {
			type: DataTypes.INTEGER,
			allowNull: true
		},
		quick_sale_color: {
			type: new DataTypes.STRING(16),
			allowNull: true
		},
		meta_title: {
			type: new DataTypes.STRING(128),
			allowNull: true
		},
		meta_description: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		meta_keywords: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		is_active: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: true
		},
		published_at: {
			type: DataTypes.DATE,
			allowNull: true
		}
	},
	{
		tableName: 'users',
		sequelize: database.sequelize,
		timestamps: true,
		createdAt: 'created_at',
		updatedAt: 'updated_at'
	}
)

export default Product
