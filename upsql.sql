-- ============================================
-- PostgreSQL Multi-Branch POS Database Design
-- Multi-Platform: Web App, Mobile App, Store Frontend
-- Optimized for Convenience Store & Retail
-- ============================================

-- Enable extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================
-- ORGANIZATION & BRANCHES
-- ============================================

CREATE TABLE organizations (
    organization_id SERIAL PRIMARY KEY,
    organization_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    owner_name VARCHAR(100),
    owner_email VARCHAR(100),
    owner_phone VARCHAR(20),
    registration_number VARCHAR(50),
    tax_id VARCHAR(50),
    logo_url VARCHAR(255),
    website_url VARCHAR(255),

    -- Subscription plan
    plan_type VARCHAR(20) CHECK (plan_type IN ('free', 'basic', 'pro', 'enterprise')) DEFAULT 'free',
    max_branches INTEGER DEFAULT 1,
    max_users INTEGER DEFAULT 3,
    max_products INTEGER DEFAULT 100,
    plan_expires_at DATE,

    -- Features enabled
    online_store_enabled BOOLEAN DEFAULT false,
    mobile_app_enabled BOOLEAN DEFAULT false,
    multi_branch_enabled BOOLEAN DEFAULT false,
    analytics_enabled BOOLEAN DEFAULT true,

    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE branches (
    branch_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    branch_code VARCHAR(20) UNIQUE NOT NULL,
    branch_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,

    -- Location details
    address TEXT,
    city VARCHAR(100),
    state_province VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'US',
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),

    -- Contact
    phone VARCHAR(20),
    email VARCHAR(100),
    manager_name VARCHAR(100),

    -- Settings
    tax_rate DECIMAL(5,4) DEFAULT 0.0000,
    currency_code VARCHAR(3) DEFAULT 'USD',
    timezone VARCHAR(50) DEFAULT 'UTC',
    receipt_footer TEXT,

    -- Branch limits
    max_users INTEGER DEFAULT 5,
    max_pos_devices INTEGER DEFAULT 3,
    current_users_count INTEGER DEFAULT 0,
    current_pos_devices INTEGER DEFAULT 0,

    -- Online store settings
    available_for_online_orders BOOLEAN DEFAULT true,
    pickup_enabled BOOLEAN DEFAULT true,
    delivery_enabled BOOLEAN DEFAULT false,
    delivery_radius_km DECIMAL(10,2), -- Delivery coverage area
    delivery_fee DECIMAL(10,2) DEFAULT 0.00,
    free_delivery_threshold DECIMAL(10,2),
    min_order_amount DECIMAL(10,2) DEFAULT 0.00,

    -- Business hours (JSON format)
    business_hours JSONB,

    -- Branch type
    branch_type VARCHAR(20) CHECK (branch_type IN ('main', 'branch', 'warehouse', 'kiosk')) DEFAULT 'branch',

    -- Status
    is_active BOOLEAN DEFAULT true,
    is_headquarters BOOLEAN DEFAULT false,
    opening_date DATE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_branches_org ON branches(organization_id);
CREATE INDEX idx_branches_active ON branches(is_active);
CREATE INDEX idx_branches_online ON branches(available_for_online_orders);

-- Branch working hours for specific dates (holidays, special hours)
CREATE TABLE branch_special_hours (
    special_hours_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) ON DELETE CASCADE,
    date DATE NOT NULL,
    is_closed BOOLEAN DEFAULT false,
    opening_time TIME,
    closing_time TIME,
    reason VARCHAR(200),
    UNIQUE(branch_id, date)
);

-- ============================================
-- USERS & AUTHENTICATION
-- ============================================

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    pin_code VARCHAR(6), -- Quick access PIN for POS

    -- Role and access
    role VARCHAR(20) CHECK (role IN ('org_owner', 'org_admin', 'branch_manager', 'cashier', 'inventory_manager', 'customer')) NOT NULL,
    default_branch_id INTEGER REFERENCES branches(branch_id), -- Primary work location

    -- Employee specific
    employee_id VARCHAR(50),
    hire_date DATE,
    hourly_rate DECIMAL(8,2),
    commission_rate DECIMAL(5,2),

    -- Customer specific (for online orders)
    customer_type VARCHAR(20) DEFAULT 'regular', -- regular, vip, wholesale

    -- Profile
    avatar_url VARCHAR(255),
    address TEXT,
    city VARCHAR(50),
    postal_code VARCHAR(20),
    date_of_birth DATE,

    -- Preferences
    preferred_language VARCHAR(5) DEFAULT 'en',
    notification_enabled BOOLEAN DEFAULT true,

    -- Security
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    phone_verified BOOLEAN DEFAULT false,
    last_login TIMESTAMP,
    failed_login_attempts INTEGER DEFAULT 0,
    locked_until TIMESTAMP,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_org ON users(organization_id);

-- User access to branches (for multi-branch access)
CREATE TABLE user_branch_access (
    access_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id) ON DELETE CASCADE,
    access_level VARCHAR(20) CHECK (access_level IN ('full', 'read_only', 'pos_only')) DEFAULT 'full',
    granted_by INTEGER REFERENCES users(user_id),
    granted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, branch_id)
);

CREATE INDEX idx_user_branch_access ON user_branch_access(user_id, branch_id);

-- API tokens for mobile/web apps
CREATE TABLE api_tokens (
    token_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id), -- Associated branch if applicable
    token_hash VARCHAR(255) UNIQUE NOT NULL,
    device_type VARCHAR(20) CHECK (device_type IN ('web', 'mobile_ios', 'mobile_android', 'pos')),
    device_name VARCHAR(100),
    device_id VARCHAR(255),
    fcm_token VARCHAR(255), -- Firebase Cloud Messaging for push notifications
    last_used TIMESTAMP,
    expires_at TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_api_tokens_user ON api_tokens(user_id);
CREATE INDEX idx_api_tokens_hash ON api_tokens(token_hash);

-- Password reset tokens
CREATE TABLE password_reset_tokens (
    reset_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    token_hash VARCHAR(255) UNIQUE NOT NULL,
    expires_at TIMESTAMP NOT NULL,
    used BOOLEAN DEFAULT false,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- SHIFTS (POS Only)
-- ============================================

CREATE TABLE shifts (
    shift_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    user_id INTEGER REFERENCES users(user_id) NOT NULL,
    pos_device_id VARCHAR(100), -- POS terminal identifier
    shift_start TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    shift_end TIMESTAMP,
    starting_cash DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    ending_cash DECIMAL(10,2),
    expected_cash DECIMAL(10,2),
    cash_difference DECIMAL(10,2),
    total_sales DECIMAL(12,2) DEFAULT 0.00,
    total_transactions INTEGER DEFAULT 0,
    notes TEXT,
    status VARCHAR(20) CHECK (status IN ('open', 'closed')) DEFAULT 'open',
    closed_by INTEGER REFERENCES users(user_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_shifts_branch ON shifts(branch_id);
CREATE INDEX idx_shifts_user ON shifts(user_id);
CREATE INDEX idx_shifts_status ON shifts(status);

-- ============================================
-- CATEGORIES
-- ============================================

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    category_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) NOT NULL,
    description TEXT,
    parent_category_id INTEGER REFERENCES categories(category_id),
    image_url VARCHAR(255),
    icon VARCHAR(50),
    color_code VARCHAR(7),
    display_order INTEGER DEFAULT 0,
    show_on_storefront BOOLEAN DEFAULT true,
    is_active BOOLEAN DEFAULT true,
    meta_title VARCHAR(200), -- SEO
    meta_description TEXT, -- SEO
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(organization_id, slug)
);

CREATE INDEX idx_categories_org ON categories(organization_id);

-- ============================================
-- PRODUCTS
-- ============================================

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    barcode VARCHAR(100),
    sku VARCHAR(50),
    slug VARCHAR(200),
    product_name VARCHAR(200) NOT NULL,
    short_description TEXT,
    long_description TEXT,
    category_id INTEGER REFERENCES categories(category_id),

    -- Pricing
    cost_price DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    selling_price DECIMAL(10,2) NOT NULL,
    compare_at_price DECIMAL(10,2),
    wholesale_price DECIMAL(10,2),

    -- Units
    unit_of_measure VARCHAR(20) DEFAULT 'piece',
    weight DECIMAL(10,3),
    dimensions VARCHAR(50),

    -- Inventory
    track_inventory BOOLEAN DEFAULT true,
    allow_backorder BOOLEAN DEFAULT false,
    global_stock INTEGER DEFAULT 0, -- Total across all branches
    min_stock_level INTEGER DEFAULT 5,
    max_stock_level INTEGER DEFAULT 100,

    -- Product details
    brand VARCHAR(100),
    manufacturer VARCHAR(100),
    supplier_name VARCHAR(100),
    supplier_code VARCHAR(50),
    origin_country VARCHAR(50),

    -- Online store
    available_online BOOLEAN DEFAULT true,
    featured BOOLEAN DEFAULT false,
    is_new BOOLEAN DEFAULT false,
    is_bestseller BOOLEAN DEFAULT false,

    -- Age restrictions
    age_restricted BOOLEAN DEFAULT false,
    min_age INTEGER,

    -- Tax
    tax_rate DECIMAL(5,4),
    tax_class VARCHAR(50),

    -- Media
    images JSONB,
    video_url VARCHAR(255),

    -- Variants
    has_variants BOOLEAN DEFAULT false,
    variant_options JSONB,

    -- POS settings
    quick_sale BOOLEAN DEFAULT false,
    quick_sale_position INTEGER,
    quick_sale_color VARCHAR(7),

    -- SEO
    meta_title VARCHAR(200),
    meta_description TEXT,
    meta_keywords TEXT,

    -- Status
    is_active BOOLEAN DEFAULT true,

    -- Timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    published_at TIMESTAMP,

    UNIQUE(organization_id, barcode),
    UNIQUE(organization_id, sku),
    UNIQUE(organization_id, slug)
);

CREATE INDEX idx_products_org ON products(organization_id);
CREATE INDEX idx_products_barcode ON products(barcode);
CREATE INDEX idx_products_sku ON products(sku);
CREATE INDEX idx_products_slug ON products(slug);
CREATE INDEX idx_products_category ON products(category_id);

-- ============================================
-- BRANCH INVENTORY
-- ============================================

CREATE TABLE branch_inventory (
    inventory_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_id INTEGER,

    current_stock INTEGER NOT NULL DEFAULT 0,
    reserved_stock INTEGER DEFAULT 0, -- Reserved for online orders
    available_stock INTEGER GENERATED ALWAYS AS (current_stock - reserved_stock) STORED,

    min_stock_level INTEGER DEFAULT 5,
    max_stock_level INTEGER DEFAULT 100,
    reorder_point INTEGER DEFAULT 10,

    location_code VARCHAR(20), -- Shelf/aisle location in this branch

    last_counted_at TIMESTAMP,
    last_restock_date DATE,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(branch_id, product_id, variant_id)
);

CREATE INDEX idx_branch_inventory_branch ON branch_inventory(branch_id);
CREATE INDEX idx_branch_inventory_product ON branch_inventory(product_id);
CREATE INDEX idx_branch_inventory_low_stock ON branch_inventory(branch_id, product_id)
    WHERE current_stock <= min_stock_level;

-- ============================================
-- PRODUCT VARIANTS
-- ============================================

CREATE TABLE product_variants (
    variant_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_sku VARCHAR(50),
    variant_name VARCHAR(100) NOT NULL,
    barcode VARCHAR(100),
    option_values JSONB,
    price_adjustment DECIMAL(10,2) DEFAULT 0.00,
    cost_price DECIMAL(10,2),
    weight DECIMAL(10,3),
    image_url VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(product_id, variant_sku)
);

CREATE INDEX idx_variants_product ON product_variants(product_id);
CREATE INDEX idx_variants_barcode ON product_variants(barcode);

-- ============================================
-- STOCK TRANSFERS BETWEEN BRANCHES
-- ============================================

CREATE TABLE stock_transfers (
    transfer_id SERIAL PRIMARY KEY,
    transfer_number VARCHAR(50) UNIQUE NOT NULL,
    from_branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    to_branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    transfer_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status VARCHAR(20) CHECK (status IN ('pending', 'in_transit', 'received', 'cancelled')) DEFAULT 'pending',
    requested_by INTEGER REFERENCES users(user_id),
    approved_by INTEGER REFERENCES users(user_id),
    received_by INTEGER REFERENCES users(user_id),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP
);

CREATE TABLE stock_transfer_items (
    transfer_item_id SERIAL PRIMARY KEY,
    transfer_id INTEGER REFERENCES stock_transfers(transfer_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    quantity_requested INTEGER NOT NULL,
    quantity_received INTEGER DEFAULT 0,
    notes TEXT
);

CREATE INDEX idx_transfers_from_branch ON stock_transfers(from_branch_id);
CREATE INDEX idx_transfers_to_branch ON stock_transfers(to_branch_id);

-- ============================================
-- PRODUCT REVIEWS (Online Store)
-- ============================================

CREATE TABLE product_reviews (
    review_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    user_id INTEGER REFERENCES users(user_id),
    rating INTEGER CHECK (rating BETWEEN 1 AND 5) NOT NULL,
    review_title VARCHAR(200),
    review_text TEXT,
    helpful_count INTEGER DEFAULT 0,
    verified_purchase BOOLEAN DEFAULT false,
    status VARCHAR(20) CHECK (status IN ('pending', 'approved', 'rejected')) DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_reviews_product ON product_reviews(product_id);
CREATE INDEX idx_reviews_user ON product_reviews(user_id);

-- ============================================
-- CUSTOMERS & LOYALTY
-- ============================================

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    user_id INTEGER UNIQUE REFERENCES users(user_id),
    phone VARCHAR(20) NOT NULL,
    full_name VARCHAR(100),
    email VARCHAR(100),
    date_of_birth DATE,

    -- Loyalty (organization-wide)
    loyalty_tier VARCHAR(20) DEFAULT 'bronze',
    loyalty_points INTEGER DEFAULT 0,
    lifetime_points INTEGER DEFAULT 0,

    -- Stats (across all branches)
    total_visits INTEGER DEFAULT 0,
    total_spent DECIMAL(12,2) DEFAULT 0.00,
    average_order_value DECIMAL(10,2) DEFAULT 0.00,
    last_visit_date DATE,
    favorite_branch_id INTEGER REFERENCES branches(branch_id),

    -- Preferences
    preferred_payment_method VARCHAR(20),
    marketing_consent BOOLEAN DEFAULT false,
    sms_consent BOOLEAN DEFAULT false,

    notes TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(organization_id, phone)
);

CREATE INDEX idx_customers_org ON customers(organization_id);
CREATE INDEX idx_customers_phone ON customers(phone);
CREATE INDEX idx_customers_email ON customers(email);

CREATE TABLE customer_addresses (
    address_id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(customer_id) ON DELETE CASCADE,
    address_type VARCHAR(20) CHECK (address_type IN ('home', 'work', 'other')) DEFAULT 'home',
    address_line1 TEXT NOT NULL,
    address_line2 TEXT,
    city VARCHAR(100) NOT NULL,
    state_province VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'US',
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    delivery_instructions TEXT,
    is_default BOOLEAN DEFAULT false,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_addresses_customer ON customer_addresses(customer_id);

-- ============================================
-- SALES / ORDERS
-- ============================================

CREATE TABLE sales (
    sale_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    order_number VARCHAR(50) UNIQUE NOT NULL,
    order_type VARCHAR(20) CHECK (order_type IN ('pos', 'online', 'mobile', 'phone')) NOT NULL,

    -- References
    shift_id INTEGER REFERENCES shifts(shift_id),
    user_id INTEGER REFERENCES users(user_id) NOT NULL,
    customer_id INTEGER REFERENCES customers(customer_id),

    -- Fulfillment
    fulfillment_type VARCHAR(20) CHECK (fulfillment_type IN ('in_store', 'pickup', 'delivery')),
    fulfillment_branch_id INTEGER REFERENCES branches(branch_id), -- Branch handling pickup/delivery
    delivery_address_id INTEGER REFERENCES customer_addresses(address_id),
    delivery_fee DECIMAL(10,2) DEFAULT 0.00,
    delivery_status VARCHAR(20) CHECK (delivery_status IN ('pending', 'assigned', 'picked_up', 'in_transit', 'delivered', 'failed')),
    estimated_delivery_time TIMESTAMP,
    actual_delivery_time TIMESTAMP,

    -- Timing
    order_datetime TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,

    -- Amounts
    subtotal DECIMAL(10,2) NOT NULL,
    tax_amount DECIMAL(10,2) DEFAULT 0.00,
    discount_amount DECIMAL(10,2) DEFAULT 0.00,
    delivery_fee_amount DECIMAL(10,2) DEFAULT 0.00,
    tip_amount DECIMAL(10,2) DEFAULT 0.00,
    total_amount DECIMAL(10,2) NOT NULL,

    -- Payment
    payment_method VARCHAR(20) CHECK (payment_method IN ('cash', 'card', 'mobile_money', 'wallet', 'bank_transfer', 'cod')),
    payment_status VARCHAR(20) CHECK (payment_status IN ('pending', 'paid', 'failed', 'refunded')) DEFAULT 'pending',
    amount_paid DECIMAL(10,2) DEFAULT 0.00,
    change_given DECIMAL(10,2) DEFAULT 0.00,
    payment_reference VARCHAR(100),

    -- Loyalty
    loyalty_points_earned INTEGER DEFAULT 0,
    loyalty_points_redeemed INTEGER DEFAULT 0,

    -- Status
    order_status VARCHAR(20) CHECK (order_status IN ('pending', 'processing', 'completed', 'cancelled', 'refunded')) DEFAULT 'pending',
    cancellation_reason TEXT,

    -- Notes
    customer_notes TEXT,
    internal_notes TEXT,

    -- Source tracking
    source_platform VARCHAR(20),
    source_device VARCHAR(100),
    ip_address VARCHAR(45),
    user_agent TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_sales_org ON sales(organization_id);
CREATE INDEX idx_sales_branch ON sales(branch_id);
CREATE INDEX idx_sales_order_number ON sales(order_number);
CREATE INDEX idx_sales_datetime ON sales(order_datetime);
CREATE INDEX idx_sales_customer ON sales(customer_id);
CREATE INDEX idx_sales_status ON sales(order_status);

CREATE TABLE sale_items (
    sale_item_id SERIAL PRIMARY KEY,
    sale_id INTEGER REFERENCES sales(sale_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    product_name VARCHAR(200) NOT NULL,
    variant_name VARCHAR(100),
    quantity DECIMAL(10,3) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    discount_amount DECIMAL(10,2) DEFAULT 0.00,
    tax_amount DECIMAL(10,2) DEFAULT 0.00,
    line_total DECIMAL(10,2) NOT NULL,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_sale_items_sale ON sale_items(sale_id);
CREATE INDEX idx_sale_items_product ON sale_items(product_id);

-- ============================================
-- SHOPPING CART (Online/Mobile)
-- ============================================

CREATE TABLE cart_items (
    cart_item_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    session_id VARCHAR(255),
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_id INTEGER REFERENCES product_variants(variant_id) ON DELETE CASCADE,
    preferred_branch_id INTEGER REFERENCES branches(branch_id), -- For pickup
    quantity INTEGER NOT NULL,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, product_id, variant_id)
);

CREATE INDEX idx_cart_user ON cart_items(user_id);
CREATE INDEX idx_cart_session ON cart_items(session_id);

-- ============================================
-- INVENTORY TRACKING
-- ============================================

CREATE TABLE inventory_log (
    log_id BIGSERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id),
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    movement_type VARCHAR(20) CHECK (movement_type IN ('purchase', 'sale', 'adjustment', 'return', 'damage', 'expired', 'transfer_out', 'transfer_in')) NOT NULL,
    quantity_change INTEGER NOT NULL,
    quantity_after INTEGER NOT NULL,
    cost_per_unit DECIMAL(10,2),
    reference_type VARCHAR(20),
    reference_id INTEGER,
    user_id INTEGER REFERENCES users(user_id),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_inventory_log_branch ON inventory_log(branch_id);
CREATE INDEX idx_inventory_log_product ON inventory_log(product_id);
CREATE INDEX idx_inventory_log_date ON inventory_log(created_at);

-- ============================================
-- PURCHASES
-- ============================================

CREATE TABLE purchases (
    purchase_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    supplier_name VARCHAR(100) NOT NULL,
    supplier_contact VARCHAR(100),
    invoice_number VARCHAR(50),
    purchase_date DATE NOT NULL DEFAULT CURRENT_DATE,
    total_amount DECIMAL(12,2) NOT NULL,
    payment_status VARCHAR(20) CHECK (payment_status IN ('paid', 'pending', 'partial')) DEFAULT 'pending',
    amount_paid DECIMAL(12,2) DEFAULT 0.00,
    user_id INTEGER REFERENCES users(user_id),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_purchases_branch ON purchases(branch_id);

CREATE TABLE purchase_items (
    purchase_item_id SERIAL PRIMARY KEY,
    purchase_id INTEGER REFERENCES purchases(purchase_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    quantity INTEGER NOT NULL,
    unit_cost DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(10,2) NOT NULL,
    expiry_date DATE
);

-- ============================================
-- EXPENSES
-- ============================================

CREATE TABLE expense_categories (
    expense_category_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    category_name VARCHAR(100) NOT NULL,
    description TEXT,
    UNIQUE(organization_id, category_name)
);

CREATE TABLE expenses (
    expense_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    expense_category_id INTEGER REFERENCES expense_categories(expense_category_id),
    expense_date DATE NOT NULL DEFAULT CURRENT_DATE,
    amount DECIMAL(10,2) NOT NULL,
    payment_method VARCHAR(20),
    description TEXT NOT NULL,
    receipt_number VARCHAR(50),
    receipt_image_url VARCHAR(255),
    user_id INTEGER REFERENCES users(user_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_expenses_branch ON expenses(branch_id);

-- ============================================
-- PROMOTIONS & COUPONS
-- ============================================

CREATE TABLE promotions (
    promotion_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    promotion_code VARCHAR(50),
    promotion_name VARCHAR(100) NOT NULL,
    description TEXT,
    discount_type VARCHAR(20) CHECK (discount_type IN ('percentage', 'fixed_amount', 'free_shipping', 'buy_x_get_y')) NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    min_purchase_amount DECIMAL(10,2) DEFAULT 0.00,
    max_discount_amount DECIMAL(10,2),
    start_date TIMESTAMP NOT NULL,
    end_date TIMESTAMP NOT NULL,
    applicable_to VARCHAR(20) CHECK (applicable_to IN ('all', 'products', 'categories')) DEFAULT 'all',
    applicable_products INTEGER[],
    applicable_categories INTEGER[],
    applicable_branches INTEGER[], -- Specific branches or NULL for all
    applicable_platforms VARCHAR(50)[],
    usage_limit INTEGER,
    usage_limit_per_customer INTEGER,
    current_usage_count INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(organization_id, promotion_code)
);

CREATE INDEX idx_promotions_org ON promotions(organization_id);

-- ============================================
-- NOTIFICATIONS
-- ============================================

CREATE TABLE notifications (
    notification_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    notification_type VARCHAR(50) CHECK (notification_type IN ('order', 'promotion', 'low_stock', 'system', 'delivery', 'transfer')) NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    action_url VARCHAR(255),
    image_url VARCHAR(255),
    is_read BOOLEAN DEFAULT false,
    read_at TIMESTAMP,
    sent_via VARCHAR(20)[],
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(user_id, is_read);

-- ============================================
-- APP BANNERS
-- ============================================

CREATE TABLE app_banners (
    banner_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    title VARCHAR(200),
    image_url VARCHAR(255) NOT NULL,
    mobile_image_url VARCHAR(255),
    link_type VARCHAR(20) CHECK (link_type IN ('product', 'category', 'promotion', 'url', 'none')) DEFAULT 'none',
    link_id INTEGER,
    link_url VARCHAR(255),
    display_order INTEGER DEFAULT 0,
    applicable_branches INTEGER[], -- Specific branches or NULL for all
    platform VARCHAR(20)[] DEFAULT ARRAY['web', 'mobile'],
    start_date TIMESTAMP,
    end_date TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ANALYTICS
-- ============================================

CREATE TABLE page_views (
    view_id BIGSERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id),
    session_id VARCHAR(255),
    page_type VARCHAR(50),
    page_id INTEGER,
    referrer TEXT,
    platform VARCHAR(20),
    device_type VARCHAR(20),
    ip_address VARCHAR(45),
    user_agent TEXT,
    viewed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_page_views_date ON page_views(viewed_at);

-- ============================================
-- SYSTEM SETTINGS
-- ============================================

CREATE TABLE system_settings (
    setting_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    setting_key VARCHAR(100) NOT NULL,
    setting_value TEXT,
    setting_type VARCHAR(20) CHECK (setting_type IN ('string', 'number', 'boolean', 'json')) DEFAULT 'string',
    description TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(organization_id, setting_key)
);

-- ============================================
-- TRIGGERS & FUNCTIONS
-- ============================================

-- Update product stock on sale
CREATE OR REPLACE FUNCTION update_branch_stock_on_sale()
RETURNS TRIGGER AS $
BEGIN
    IF (SELECT track_inventory FROM products WHERE product_id = NEW.product_id) THEN
        -- Get branch_id from sale
        DECLARE
            v_branch_id INTEGER;
        BEGIN
            SELECT branch_id INTO v_branch_id FROM sales WHERE sale_id = NEW.sale_id;

            IF NEW.variant_id IS NULL THEN
                -- Update branch inventory
                UPDATE branch_inventory
                SET current_stock = current_stock - NEW.quantity::INTEGER,
                    updated_at = CURRENT_TIMESTAMP
                WHERE branch_id = v_branch_id AND product_id = NEW.product_id AND variant_id IS NULL;

                -- Update global stock
                UPDATE products
                SET global_stock = global_stock - NEW.quantity::INTEGER,
                    updated_at = CURRENT_TIMESTAMP
                WHERE product_id = NEW.product_id;
            ELSE
                -- Update branch inventory for variant
                UPDATE branch_inventory
                SET current_stock = current_stock - NEW.quantity::INTEGER,
                    updated_at = CURRENT_TIMESTAMP
                WHERE branch_id = v_branch_id AND product_id = NEW.product_id AND variant_id = NEW.variant_id;
            END IF;

            -- Log inventory movement
            INSERT INTO inventory_log (branch_id, product_id, variant_id, movement_type, quantity_change, quantity_after, reference_type, reference_id)
            VALUES (
                v_branch_id,
                NEW.product_id,
                NEW.variant_id,
                'sale',
                -NEW.quantity::INTEGER,
                (SELECT current_stock FROM branch_inventory WHERE branch_id = v_branch_id AND product_id = NEW.product_id AND (variant_id = NEW.variant_id OR (variant_id IS NULL AND NEW.variant_id IS NULL))),
                'sale',
                NEW.sale_id
            );
        END;
    END IF;
    RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_branch_stock_on_sale
AFTER INSERT ON sale_items
FOR EACH ROW EXECUTE FUNCTION update_branch_stock_on_sale();

-- Update customer stats
CREATE OR REPLACE FUNCTION update_customer_stats()
RETURNS TRIGGER AS $
BEGIN
    IF NEW.customer_id IS NOT NULL AND NEW.order_status = 'completed' THEN
        UPDATE customers
        SET total_visits = total_visits + 1,
            total_spent = total_spent + NEW.total_amount,
            average_order_value = (total_spent + NEW.total_amount) / (total_visits + 1),
            last_visit_date = CURRENT_DATE,
            loyalty_points = loyalty_points + NEW.loyalty_points_earned - NEW.loyalty_points_redeemed,
            lifetime_points = lifetime_points + NEW.loyalty_points_earned,
            favorite_branch_id = NEW.branch_id,
            updated_at = CURRENT_TIMESTAMP
        WHERE customer_id = NEW.customer_id;
    END IF;
    RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_customer_stats
AFTER INSERT ON sales
FOR EACH ROW EXECUTE FUNCTION update_customer_stats();

-- Update shift totals
CREATE OR REPLACE FUNCTION update_shift_totals()
RETURNS TRIGGER AS $
BEGIN
    IF NEW.order_status = 'completed' AND NEW.shift_id IS NOT NULL THEN
        UPDATE shifts
        SET total_sales = total_sales + NEW.total_amount,
            total_transactions = total_transactions + 1
        WHERE shift_id = NEW.shift_id;
    END IF;
    RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_shift_totals
AFTER INSERT ON sales
FOR EACH ROW EXECUTE FUNCTION update_shift_totals();

-- Check user limit for branch
CREATE OR REPLACE FUNCTION check_branch_user_limit()
RETURNS TRIGGER AS $
DECLARE
    v_current_users INTEGER;
    v_max_users INTEGER;
BEGIN
    IF TG_OP = 'INSERT' THEN
        -- Get current count and limit
        SELECT current_users_count, max_users INTO v_current_users, v_max_users
        FROM branches WHERE branch_id = NEW.default_branch_id;

        IF v_current_users >= v_max_users THEN
            RAISE EXCEPTION 'Branch has reached maximum user limit of %', v_max_users;
        END IF;

        -- Increment counter
        UPDATE branches SET current_users_count = current_users_count + 1
        WHERE branch_id = NEW.default_branch_id;
    ELSIF TG_OP = 'DELETE' THEN
        -- Decrement counter
        UPDATE branches SET current_users_count = current_users_count - 1
        WHERE branch_id = OLD.default_branch_id AND current_users_count > 0;
    END IF;

    RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_branch_user_limit
BEFORE INSERT OR DELETE ON users
FOR EACH ROW EXECUTE FUNCTION check_branch_user_limit();

-- Check organization limits
CREATE OR REPLACE FUNCTION check_organization_limits()
RETURNS TRIGGER AS $
DECLARE
    v_org_id INTEGER;
    v_current_count INTEGER;
    v_max_limit INTEGER;
BEGIN
    v_org_id := NEW.organization_id;

    IF TG_TABLE_NAME = 'branches' THEN
        SELECT COUNT(*), max_branches INTO v_current_count, v_max_limit
        FROM branches b
        JOIN organizations o ON b.organization_id = o.organization_id
        WHERE b.organization_id = v_org_id
        GROUP BY o.max_branches;

        IF v_current_count >= v_max_limit THEN
            RAISE EXCEPTION 'Organization has reached maximum branch limit of %. Please upgrade your plan.', v_max_limit;
        END IF;
    ELSIF TG_TABLE_NAME = 'products' THEN
        SELECT COUNT(*), max_products INTO v_current_count, v_max_limit
        FROM products p
        JOIN organizations o ON p.organization_id = o.organization_id
        WHERE p.organization_id = v_org_id
        GROUP BY o.max_products;

        IF v_current_count >= v_max_limit THEN
            RAISE EXCEPTION 'Organization has reached maximum product limit of %. Please upgrade your plan.', v_max_limit;
        END IF;
    ELSIF TG_TABLE_NAME = 'users' THEN
        SELECT COUNT(*), max_users INTO v_current_count, v_max_limit
        FROM users u
        JOIN organizations o ON u.organization_id = o.organization_id
        WHERE u.organization_id = v_org_id AND u.role != 'customer'
        GROUP BY o.max_users;

        IF v_current_count >= v_max_limit THEN
            RAISE EXCEPTION 'Organization has reached maximum user limit of %. Please upgrade your plan.', v_max_limit;
        END IF;
    END IF;

    RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_branch_limit
BEFORE INSERT ON branches
FOR EACH ROW EXECUTE FUNCTION check_organization_limits();

CREATE TRIGGER trigger_check_product_limit
BEFORE INSERT ON products
FOR EACH ROW EXECUTE FUNCTION check_organization_limits();

CREATE TRIGGER trigger_check_user_limit
BEFORE INSERT ON users
FOR EACH ROW EXECUTE FUNCTION check_organization_limits();

-- Process stock transfer
CREATE OR REPLACE FUNCTION process_stock_transfer()
RETURNS TRIGGER AS $
BEGIN
    IF NEW.status = 'received' AND OLD.status != 'received' THEN
        -- Update inventory for all transfer items
        FOR item IN SELECT * FROM stock_transfer_items WHERE transfer_id = NEW.transfer_id
        LOOP
            -- Decrease from source branch
            UPDATE branch_inventory
            SET current_stock = current_stock - item.quantity_received,
                updated_at = CURRENT_TIMESTAMP
            WHERE branch_id = NEW.from_branch_id
                AND product_id = item.product_id
                AND (variant_id = item.variant_id OR (variant_id IS NULL AND item.variant_id IS NULL));

            -- Increase in destination branch
            UPDATE branch_inventory
            SET current_stock = current_stock + item.quantity_received,
                updated_at = CURRENT_TIMESTAMP
            WHERE branch_id = NEW.to_branch_id
                AND product_id = item.product_id
                AND (variant_id = item.variant_id OR (variant_id IS NULL AND item.variant_id IS NULL));

            -- Log movements
            INSERT INTO inventory_log (branch_id, product_id, variant_id, movement_type, quantity_change, quantity_after, reference_type, reference_id)
            VALUES
                (NEW.from_branch_id, item.product_id, item.variant_id, 'transfer_out', -item.quantity_received,
                 (SELECT current_stock FROM branch_inventory WHERE branch_id = NEW.from_branch_id AND product_id = item.product_id), 'transfer', NEW.transfer_id),
                (NEW.to_branch_id, item.product_id, item.variant_id, 'transfer_in', item.quantity_received,
                 (SELECT current_stock FROM branch_inventory WHERE branch_id = NEW.to_branch_id AND product_id = item.product_id), 'transfer', NEW.transfer_id);
        END LOOP;

        NEW.completed_at := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_process_stock_transfer
BEFORE UPDATE ON stock_transfers
FOR EACH ROW EXECUTE FUNCTION process_stock_transfer();

-- Update timestamps
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER update_organizations_timestamp BEFORE UPDATE ON organizations
FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_branches_timestamp BEFORE UPDATE ON branches
FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_users_timestamp BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_products_timestamp BEFORE UPDATE ON products
FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_customers_timestamp BEFORE UPDATE ON customers
FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_sales_timestamp BEFORE UPDATE ON sales
FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ============================================
-- VIEWS FOR REPORTING
-- ============================================

-- Low stock by branch
CREATE VIEW v_low_stock_by_branch AS
SELECT
    b.branch_id,
    b.branch_name,
    p.product_id,
    p.product_name,
    p.barcode,
    p.sku,
    c.category_name,
    bi.current_stock,
    bi.min_stock_level,
    p.supplier_name,
    bi.location_code,
    p.selling_price * bi.min_stock_level as reorder_value
FROM branch_inventory bi
JOIN branches b ON bi.branch_id = b.branch_id
JOIN products p ON bi.product_id = p.product_id
LEFT JOIN categories c ON p.category_id = c.category_id
WHERE p.track_inventory = true
    AND bi.current_stock <= bi.min_stock_level
    AND p.is_active = true
    AND b.is_active = true
ORDER BY b.branch_name, bi.current_stock ASC;

-- Sales summary by branch
CREATE VIEW v_branch_sales_summary AS
SELECT
    b.branch_id,
    b.branch_name,
    DATE(s.order_datetime) as sale_date,
    COUNT(*) as total_orders,
    SUM(s.total_amount) as total_sales,
    SUM(s.tax_amount) as total_tax,
    AVG(s.total_amount) as avg_order_value,
    SUM(CASE WHEN s.payment_method = 'cash' THEN s.total_amount ELSE 0 END) as cash_sales,
    SUM(CASE WHEN s.payment_method = 'card' THEN s.total_amount ELSE 0 END) as card_sales,
    SUM(CASE WHEN s.order_type = 'online' THEN s.total_amount ELSE 0 END) as online_sales,
    SUM(CASE WHEN s.order_type = 'pos' THEN s.total_amount ELSE 0 END) as pos_sales
FROM sales s
JOIN branches b ON s.branch_id = b.branch_id
WHERE s.order_status = 'completed'
GROUP BY b.branch_id, b.branch_name, DATE(s.order_datetime)
ORDER BY sale_date DESC, b.branch_name;

-- Branch performance comparison
CREATE VIEW v_branch_performance AS
SELECT
    b.branch_id,
    b.branch_name,
    b.city,
    COUNT(DISTINCT s.sale_id) as total_orders,
    SUM(s.total_amount) as total_revenue,
    AVG(s.total_amount) as avg_order_value,
    COUNT(DISTINCT s.customer_id) as unique_customers,
    SUM(si.quantity) as items_sold,
    SUM(s.total_amount - (si.quantity * p.cost_price)) as gross_profit,
    ROUND(((SUM(s.total_amount - (si.quantity * p.cost_price)) / NULLIF(SUM(s.total_amount), 0)) * 100), 2) as profit_margin_pct
FROM branches b
LEFT JOIN sales s ON b.branch_id = s.branch_id AND s.order_status = 'completed'
LEFT JOIN sale_items si ON s.sale_id = si.sale_id
LEFT JOIN products p ON si.product_id = p.product_id
WHERE b.is_active = true
    AND s.order_datetime >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY b.branch_id, b.branch_name, b.city
ORDER BY total_revenue DESC;

-- Top products by branch
CREATE VIEW v_top_products_by_branch AS
SELECT
    b.branch_id,
    b.branch_name,
    p.product_id,
    p.product_name,
    c.category_name,
    SUM(si.quantity) as total_qty_sold,
    COUNT(DISTINCT s.sale_id) as times_sold,
    SUM(si.line_total) as total_revenue,
    bi.current_stock
FROM branches b
JOIN sales s ON b.branch_id = s.branch_id
JOIN sale_items si ON s.sale_id = si.sale_id
JOIN products p ON si.product_id = p.product_id
LEFT JOIN categories c ON p.category_id = c.category_id
LEFT JOIN branch_inventory bi ON b.branch_id = bi.branch_id AND p.product_id = bi.product_id
WHERE s.order_status = 'completed'
    AND s.order_datetime >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY b.branch_id, b.branch_name, p.product_id, p.product_name, c.category_name, bi.current_stock
ORDER BY b.branch_name, total_revenue DESC;

-- Organization overview
CREATE VIEW v_organization_overview AS
SELECT
    o.organization_id,
    o.organization_name,
    o.plan_type,
    COUNT(DISTINCT b.branch_id) as total_branches,
    COUNT(DISTINCT CASE WHEN b.is_active THEN b.branch_id END) as active_branches,
    COUNT(DISTINCT u.user_id) as total_users,
    COUNT(DISTINCT p.product_id) as total_products,
    COUNT(DISTINCT c.customer_id) as total_customers,
    o.max_branches,
    o.max_users,
    o.max_products
FROM organizations o
LEFT JOIN branches b ON o.organization_id = b.organization_id
LEFT JOIN users u ON o.organization_id = u.organization_id AND u.role != 'customer'
LEFT JOIN products p ON o.organization_id = p.organization_id
LEFT JOIN customers c ON o.organization_id = c.organization_id
GROUP BY o.organization_id;

-- Stock transfer summary
CREATE VIEW v_stock_transfers_summary AS
SELECT
    st.transfer_id,
    st.transfer_number,
    bf.branch_name as from_branch,
    bt.branch_name as to_branch,
    st.transfer_date,
    st.status,
    COUNT(sti.transfer_item_id) as total_items,
    SUM(sti.quantity_requested) as total_quantity,
    u1.full_name as requested_by_name,
    u2.full_name as received_by_name
FROM stock_transfers st
JOIN branches bf ON st.from_branch_id = bf.branch_id
JOIN branches bt ON st.to_branch_id = bt.branch_id
LEFT JOIN stock_transfer_items sti ON st.transfer_id = sti.transfer_id
LEFT JOIN users u1 ON st.requested_by = u1.user_id
LEFT JOIN users u2 ON st.received_by = u2.user_id
GROUP BY st.transfer_id, bf.branch_name, bt.branch_name, u1.full_name, u2.full_name
ORDER BY st.transfer_date DESC;

-- Employee performance by branch
CREATE VIEW v_employee_performance AS
SELECT
    u.user_id,
    u.full_name,
    u.role,
    b.branch_name,
    COUNT(DISTINCT s.sale_id) as total_sales,
    SUM(s.total_amount) as total_revenue,
    AVG(s.total_amount) as avg_sale_value,
    COUNT(DISTINCT DATE(s.order_datetime)) as days_worked
FROM users u
JOIN branches b ON u.default_branch_id = b.branch_id
LEFT JOIN sales s ON u.user_id = s.user_id AND s.order_status = 'completed'
WHERE u.role IN ('cashier', 'branch_manager')
    AND s.order_datetime >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY u.user_id, u.full_name, u.role, b.branch_name
ORDER BY total_revenue DESC;

-- ============================================
-- INITIAL SEED DATA
-- ============================================

-- Insert sample organization
INSERT INTO organizations (
    organization_name,
    slug,
    plan_type,
    max_branches,
    max_users,
    max_products,
    online_store_enabled,
    mobile_app_enabled,
    multi_branch_enabled
) VALUES (
    'Demo Convenience Store Chain',
    'demo-store',
    'pro',
    5,
    20,
    1000,
    true,
    true,
    true
);

-- Insert main branch
INSERT INTO branches (
    organization_id,
    branch_code,
    branch_name,
    slug,
    address,
    city,
    state_province,
    postal_code,
    phone,
    email,
    tax_rate,
    branch_type,
    is_headquarters,
    available_for_online_orders,
    pickup_enabled,
    delivery_enabled,
    max_users,
    business_hours
) VALUES (
    1,
    'MAIN-001',
    'Downtown Main Store',
    'downtown-main',
    '123 Main Street',
    'New York',
    'NY',
    '10001',
    '+1-555-0100',
    'downtown@demostore.com',
    0.0825,
    'main',
    true,
    true,
    true,
    true,
    10,
    '{"monday": {"open": "06:00", "close": "22:00"}, "tuesday": {"open": "06:00", "close": "22:00"}, "wednesday": {"open": "06:00", "close": "22:00"}, "thursday": {"open": "06:00", "close": "22:00"}, "friday": {"open": "06:00", "close": "23:00"}, "saturday": {"open": "07:00", "close": "23:00"}, "sunday": {"open": "07:00", "close": "21:00"}}'::jsonb
);

-- Insert second branch
INSERT INTO branches (
    organization_id,
    branch_code,
    branch_name,
    slug,
    address,
    city,
    state_province,
    postal_code,
    phone,
    email,
    tax_rate,
    branch_type,
    available_for_online_orders,
    pickup_enabled,
    delivery_enabled,
    max_users,
    business_hours
) VALUES (
    1,
    'BR-002',
    'Uptown Branch',
    'uptown-branch',
    '456 Park Avenue',
    'New York',
    'NY',
    '10022',
    '+1-555-0200',
    'uptown@demostore.com',
    0.0825,
    'branch',
    true,
    true,
    true,
    8,
    '{"monday": {"open": "07:00", "close": "21:00"}, "tuesday": {"open": "07:00", "close": "21:00"}, "wednesday": {"open": "07:00", "close": "21:00"}, "thursday": {"open": "07:00", "close": "21:00"}, "friday": {"open": "07:00", "close": "22:00"}, "saturday": {"open": "08:00", "close": "22:00"}, "sunday": {"open": "08:00", "close": "20:00"}}'::jsonb
);

-- Insert admin user
INSERT INTO users (
    organization_id,
    username,
    email,
    password_hash,
    full_name,
    role,
    default_branch_id,
    is_active,
    email_verified
) VALUES (
    1,
    'admin',
    'admin@demostore.com',
    '$2b$10$xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
    'System Administrator',
    'org_admin',
    1,
    true,
    true
);

-- Insert branch manager
INSERT INTO users (
    organization_id,
    username,
    email,
    password_hash,
    full_name,
    phone,
    pin_code,
    role,
    default_branch_id,
    employee_id,
    is_active
) VALUES (
    1,
    'manager1',
    'manager@demostore.com',
    '$2b$10$xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
    'John Manager',
    '+1-555-0101',
    '1234',
    'branch_manager',
    1,
    'EMP001',
    true
);

-- Grant branch access
INSERT INTO user_branch_access (user_id, branch_id, access_level) VALUES
(2, 1, 'full'),
(2, 2, 'read_only');

-- Insert expense categories
INSERT INTO expense_categories (organization_id, category_name, description) VALUES
(1, 'Rent & Utilities', 'Monthly rent, electricity, water, internet'),
(1, 'Salaries & Wages', 'Employee salaries and commissions'),
(1, 'Supplies', 'Office supplies, cleaning supplies, bags'),
(1, 'Equipment', 'POS equipment, shelving, refrigeration'),
(1, 'Marketing', 'Advertising, social media, promotions'),
(1, 'Maintenance', 'Repairs and maintenance'),
(1, 'Transportation', 'Delivery vehicle costs, fuel'),
(1, 'Other', 'Miscellaneous expenses');

-- Insert categories
INSERT INTO categories (organization_id, category_name, slug, display_order, color_code, icon, show_on_storefront) VALUES
(1, 'Beverages', 'beverages', 1, '#FF6B6B', 'coffee', true),
(1, 'Snacks & Chips', 'snacks-chips', 2, '#4ECDC4', 'cookie', true),
(1, 'Groceries', 'groceries', 3, '#45B7D1', 'shopping-basket', true),
(1, 'Dairy & Eggs', 'dairy-eggs', 4, '#FFA07A', 'milk', true),
(1, 'Frozen Foods', 'frozen-foods', 5, '#98D8C8', 'snowflake', true),
(1, 'Personal Care', 'personal-care', 6, '#F7B731', 'spray-can', true),
(1, 'Household', 'household', 7, '#5F27CD', 'home', true),
(1, 'Health & Pharmacy', 'health-pharmacy', 8, '#58D68D', 'pills', true);

-- Insert system settings
INSERT INTO system_settings (organization_id, setting_key, setting_value, setting_type, description) VALUES
(1, 'loyalty_points_per_dollar', '1', 'number', 'Points earned per dollar spent'),
(1, 'points_redemption_value', '0.01', 'number', 'Dollar value per point'),
(1, 'min_points_for_redemption', '100', 'number', 'Minimum points to redeem'),
(1, 'order_number_prefix', 'ORD', 'string', 'Prefix for order numbers'),
(1, 'enable_stock_transfers', 'true', 'boolean', 'Allow transfers between branches'),
(1, 'low_stock_notification', 'true', 'boolean', 'Enable low stock alerts'),
(1, 'auto_approve_transfers', 'false', 'boolean', 'Auto-approve stock transfers');

-- ============================================
-- USEFUL QUERIES FOR MULTI-BRANCH OPERATIONS
-- ============================================

-- Example: Check if user can access a branch
/*
SELECT EXISTS (
    SELECT 1 FROM user_branch_access
    WHERE user_id = $user_id AND branch_id = $branch_id
    UNION
    SELECT 1 FROM users
    WHERE user_id = $user_id AND role IN ('org_owner', 'org_admin')
) as has_access;
*/

-- Example: Get available stock across all branches for online orders
/*
SELECT
    p.product_id,
    p.product_name,
    SUM(bi.available_stock) as total_available,
    json_agg(json_build_object(
        'branch_id', b.branch_id,
        'branch_name', b.branch_name,
        'stock', bi.available_stock,
        'pickup_enabled', b.pickup_enabled
    )) as branch_availability
FROM products p
JOIN branch_inventory bi ON p.product_id = bi.product_id
JOIN branches b ON bi.branch_id = b.branch_id
WHERE p.available_online = true
    AND b.available_for_online_orders = true
    AND bi.available_stock > 0
GROUP BY p.product_id, p.product_name;
*/

-- Example: Transfer stock between branches
/*
-- Step 1: Create transfer request
INSERT INTO stock_transfers (transfer_number, from_branch_id, to_branch_id, requested_by, status)
VALUES ('TRF-2025-001', 1, 2, $user_id, 'pending');

-- Step 2: Add items
INSERT INTO stock_transfer_items (transfer_id, product_id, quantity_requested)
VALUES ($transfer_id, $product_id, $quantity);

-- Step 3: Mark as received (triggers inventory update)
UPDATE stock_transfers
SET status = 'received', received_by = $user_id
WHERE transfer_id = $transfer_id;
*/