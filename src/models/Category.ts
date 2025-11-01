import { DataTypes, Model } from 'sequelize'
import database from '../config/database'

interface CategoryAttributes {
	category_id?: number
	category_name: string
	slug: string
	description?: string
	parent_category_id?: number
	image_url?: string
	icon: string
	color_code?: string
	display_order?: number
	show_on_storefront?: boolean
	is_active?: boolean
	meta_title?: string
	meta_description?: string
}

class Category extends Model<CategoryAttributes> implements CategoryAttributes {
	public category_id!: number
	public category_name!: string
	public slug!: string
	public description!: string
	public parent_category_id!: number
	public image_url!: string
	public icon!: string
	public color_code!: string
	public display_order!: number
	public show_on_storefront!: boolean
	public is_active!: boolean
	public meta_title!: string
	public meta_description!: string

	// Timestamps
	public readonly created_at!: Date
	public readonly updated_at!: Date
}

Category.init(
	{
		category_id: {
			type: DataTypes.INTEGER,
			autoIncrement: true,
			primaryKey: true
		},
		category_name: {
			type: new DataTypes.STRING(128),
			allowNull: false
		},
		slug: {
			type: new DataTypes.STRING(128),
			allowNull: false,
			unique: true
		},
		description: {
			type: new DataTypes.TEXT(),
			allowNull: true
		},
		parent_category_id: {
			type: DataTypes.INTEGER,
			allowNull: true
		},
		image_url: {
			type: new DataTypes.STRING(256),
			allowNull: true
		},
		icon: {
			type: new DataTypes.STRING(64),
			allowNull: false
		},
		color_code: {
			type: new DataTypes.STRING(16),
			allowNull: true
		},
		display_order: {
			type: DataTypes.INTEGER,
			allowNull: true
		},
		show_on_storefront: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: true
		},
		is_active: {
			type: DataTypes.BOOLEAN,
			allowNull: false,
			defaultValue: true
		},
		meta_title: {
			type: new DataTypes.STRING(128),
			allowNull: true
		},
		meta_description: {
			type: new DataTypes.STRING(256),
			allowNull: true
		}
	},
	{
		tableName: 'categories',
		sequelize: database.sequelize,
		timestamps: true,
		createdAt: 'created_at',
		updatedAt: 'updated_at'
	}
)

export default Category
