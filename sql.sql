-- ============================================
-- PostgreSQL POS Database Design
-- Multi-Platform: Web App, Mobile App, Store Frontend
-- Optimized for Convenience Store & Retail
-- ============================================

-- Enable extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================
-- STORE CONFIGURATION
-- ============================================

CREATE TABLE store_config (
    config_id SERIAL PRIMARY KEY,
    store_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL, -- For web storefront URL
    address TEXT,
    phone VARCHAR(20),
    email VARCHAR(100),
    website_url VARCHAR(255),
    tax_rate DECIMAL(5,4) DEFAULT 0.0000,
    currency_code VARCHAR(3) DEFAULT 'USD',
    receipt_footer TEXT,
    logo_url VARCHAR(255),
    banner_url VARCHAR(255),
    timezone VARCHAR(50) DEFAULT 'UTC',

    -- Online store settings
    online_store_enabled BOOLEAN DEFAULT false,
    min_order_amount DECIMAL(10,2) DEFAULT 0.00,
    delivery_enabled BOOLEAN DEFAULT false,
    pickup_enabled BOOLEAN DEFAULT true,
    delivery_fee DECIMAL(10,2) DEFAULT 0.00,
    free_delivery_threshold DECIMAL(10,2),

    -- Business hours (JSON format)
    business_hours JSONB,

    -- Social media
    facebook_url VARCHAR(255),
    instagram_url VARCHAR(255),

    -- API settings
    api_enabled BOOLEAN DEFAULT true,
    webhook_url VARCHAR(255),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- USERS & AUTHENTICATION
-- ============================================

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    pin_code VARCHAR(6), -- Quick access PIN for POS
    role VARCHAR(20) CHECK (role IN ('owner', 'manager', 'cashier', 'customer')) NOT NULL,

    -- Employee specific
    hourly_rate DECIMAL(8,2),
    commission_rate DECIMAL(5,2),

    -- Customer specific (for online orders)
    customer_type VARCHAR(20) DEFAULT 'regular', -- regular, vip, wholesale

    -- Profile
    avatar_url VARCHAR(255),
    address TEXT,
    city VARCHAR(50),
    postal_code VARCHAR(20),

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

-- API tokens for mobile/web apps
CREATE TABLE api_tokens (
    token_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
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
    user_id INTEGER REFERENCES users(user_id) NOT NULL,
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
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_shifts_user ON shifts(user_id);
CREATE INDEX idx_shifts_status ON shifts(status);

-- ============================================
-- CATEGORIES
-- ============================================

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    slug VARCHAR(100) UNIQUE NOT NULL,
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
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- PRODUCTS
-- ============================================

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    barcode VARCHAR(100) UNIQUE,
    sku VARCHAR(50) UNIQUE,
    slug VARCHAR(200) UNIQUE, -- For web URLs
    product_name VARCHAR(200) NOT NULL,
    short_description TEXT,
    long_description TEXT,
    category_id INTEGER REFERENCES categories(category_id),

    -- Pricing
    cost_price DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    selling_price DECIMAL(10,2) NOT NULL,
    compare_at_price DECIMAL(10,2), -- Original price for showing discounts
    wholesale_price DECIMAL(10,2),

    -- Units
    unit_of_measure VARCHAR(20) DEFAULT 'piece',
    weight DECIMAL(10,3), -- in kg
    dimensions VARCHAR(50), -- LxWxH in cm

    -- Inventory
    track_inventory BOOLEAN DEFAULT true,
    current_stock INTEGER DEFAULT 0,
    min_stock_level INTEGER DEFAULT 5,
    max_stock_level INTEGER DEFAULT 100,
    allow_backorder BOOLEAN DEFAULT false,

    -- Product details
    brand VARCHAR(100),
    manufacturer VARCHAR(100),
    supplier_name VARCHAR(100),
    supplier_code VARCHAR(50),
    origin_country VARCHAR(50),

    -- Store location
    location_code VARCHAR(20), -- Aisle/shelf

    -- Online store
    available_online BOOLEAN DEFAULT true,
    featured BOOLEAN DEFAULT false,
    is_new BOOLEAN DEFAULT false,
    is_bestseller BOOLEAN DEFAULT false,

    -- Age restrictions
    age_restricted BOOLEAN DEFAULT false,
    min_age INTEGER, -- 18 for alcohol/tobacco

    -- Tax
    tax_rate DECIMAL(5,4),
    tax_class VARCHAR(50),

    -- Media
    images JSONB, -- Array of image URLs
    video_url VARCHAR(255),

    -- Variants
    has_variants BOOLEAN DEFAULT false,
    variant_options JSONB, -- e.g., {"size": ["Small", "Large"], "color": ["Red", "Blue"]}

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
    published_at TIMESTAMP
);

CREATE INDEX idx_products_barcode ON products(barcode);
CREATE INDEX idx_products_sku ON products(sku);
CREATE INDEX idx_products_slug ON products(slug);
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_online ON products(available_online, is_active);
CREATE INDEX idx_products_featured ON products(featured, is_active);

-- ============================================
-- PRODUCT VARIANTS
-- ============================================

CREATE TABLE product_variants (
    variant_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_sku VARCHAR(50) UNIQUE,
    variant_name VARCHAR(100) NOT NULL,
    barcode VARCHAR(100) UNIQUE,
    option_values JSONB, -- e.g., {"size": "Large", "color": "Red"}
    price_adjustment DECIMAL(10,2) DEFAULT 0.00,
    cost_price DECIMAL(10,2),
    weight DECIMAL(10,3),
    current_stock INTEGER DEFAULT 0,
    image_url VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_variants_product ON product_variants(product_id);
CREATE INDEX idx_variants_barcode ON product_variants(barcode);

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
    user_id INTEGER UNIQUE REFERENCES users(user_id), -- Link to user account for online
    phone VARCHAR(20) UNIQUE NOT NULL,
    full_name VARCHAR(100),
    email VARCHAR(100),
    date_of_birth DATE,

    -- Loyalty
    loyalty_tier VARCHAR(20) DEFAULT 'bronze', -- bronze, silver, gold, platinum
    loyalty_points INTEGER DEFAULT 0,
    lifetime_points INTEGER DEFAULT 0,

    -- Stats
    total_visits INTEGER DEFAULT 0,
    total_spent DECIMAL(12,2) DEFAULT 0.00,
    average_order_value DECIMAL(10,2) DEFAULT 0.00,
    last_visit_date DATE,

    -- Preferences
    preferred_payment_method VARCHAR(20),
    marketing_consent BOOLEAN DEFAULT false,
    sms_consent BOOLEAN DEFAULT false,

    -- Addresses (for online orders)
    default_address_id INTEGER,

    notes TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_customers_phone ON customers(phone);
CREATE INDEX idx_customers_email ON customers(email);
CREATE INDEX idx_customers_user ON customers(user_id);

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
    order_number VARCHAR(50) UNIQUE NOT NULL,
    order_type VARCHAR(20) CHECK (order_type IN ('pos', 'online', 'mobile', 'phone')) NOT NULL,

    -- References
    shift_id INTEGER REFERENCES shifts(shift_id),
    user_id INTEGER REFERENCES users(user_id) NOT NULL,
    customer_id INTEGER REFERENCES customers(customer_id),

    -- Fulfillment
    fulfillment_type VARCHAR(20) CHECK (fulfillment_type IN ('in_store', 'pickup', 'delivery')),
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

    -- Customer notes
    customer_notes TEXT,
    internal_notes TEXT,

    -- Source tracking
    source_platform VARCHAR(20), -- web, mobile_ios, mobile_android, pos
    source_device VARCHAR(100),
    ip_address VARCHAR(45),
    user_agent TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_sales_order_number ON sales(order_number);
CREATE INDEX idx_sales_datetime ON sales(order_datetime);
CREATE INDEX idx_sales_customer ON sales(customer_id);
CREATE INDEX idx_sales_status ON sales(order_status);
CREATE INDEX idx_sales_type ON sales(order_type);
CREATE INDEX idx_sales_delivery_status ON sales(delivery_status);

-- ============================================
-- SALE ITEMS
-- ============================================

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
    session_id VARCHAR(255), -- For guest users
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_id INTEGER REFERENCES product_variants(variant_id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, product_id, variant_id)
);

CREATE INDEX idx_cart_user ON cart_items(user_id);
CREATE INDEX idx_cart_session ON cart_items(session_id);

-- ============================================
-- WISHLISTS (Online/Mobile)
-- ============================================

CREATE TABLE wishlist_items (
    wishlist_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, product_id)
);

-- ============================================
-- INVENTORY TRACKING
-- ============================================

CREATE TABLE inventory_log (
    log_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    movement_type VARCHAR(20) CHECK (movement_type IN ('purchase', 'sale', 'adjustment', 'return', 'damage', 'expired', 'transfer')) NOT NULL,
    quantity_change INTEGER NOT NULL,
    quantity_after INTEGER NOT NULL,
    cost_per_unit DECIMAL(10,2),
    reference_type VARCHAR(20),
    reference_id INTEGER,
    user_id INTEGER REFERENCES users(user_id),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_inventory_log_product ON inventory_log(product_id);
CREATE INDEX idx_inventory_log_date ON inventory_log(created_at);

-- ============================================
-- PURCHASES
-- ============================================

CREATE TABLE purchases (
    purchase_id SERIAL PRIMARY KEY,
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
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE expenses (
    expense_id SERIAL PRIMARY KEY,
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

-- ============================================
-- PROMOTIONS & COUPONS
-- ============================================

CREATE TABLE promotions (
    promotion_id SERIAL PRIMARY KEY,
    promotion_code VARCHAR(50) UNIQUE,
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
    applicable_platforms VARCHAR(50)[], -- ['web', 'mobile', 'pos']
    usage_limit INTEGER,
    usage_limit_per_customer INTEGER,
    current_usage_count INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE promotion_usage (
    usage_id SERIAL PRIMARY KEY,
    promotion_id INTEGER REFERENCES promotions(promotion_id),
    sale_id INTEGER REFERENCES sales(sale_id),
    customer_id INTEGER REFERENCES customers(customer_id),
    discount_applied DECIMAL(10,2) NOT NULL,
    used_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- NOTIFICATIONS
-- ============================================

CREATE TABLE notifications (
    notification_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    notification_type VARCHAR(50) CHECK (notification_type IN ('order', 'promotion', 'low_stock', 'system', 'delivery')) NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    action_url VARCHAR(255),
    image_url VARCHAR(255),
    is_read BOOLEAN DEFAULT false,
    read_at TIMESTAMP,
    sent_via VARCHAR(20)[], -- ['push', 'email', 'sms']
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(user_id, is_read);

-- ============================================
-- APP BANNERS & SLIDERS
-- ============================================

CREATE TABLE app_banners (
    banner_id SERIAL PRIMARY KEY,
    title VARCHAR(200),
    image_url VARCHAR(255) NOT NULL,
    mobile_image_url VARCHAR(255),
    link_type VARCHAR(20) CHECK (link_type IN ('product', 'category', 'promotion', 'url', 'none')) DEFAULT 'none',
    link_id INTEGER,
    link_url VARCHAR(255),
    display_order INTEGER DEFAULT 0,
    platform VARCHAR(20)[] DEFAULT ARRAY['web', 'mobile'], -- Where to show
    start_date TIMESTAMP,
    end_date TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ANALYTICS & TRACKING
-- ============================================

CREATE TABLE page_views (
    view_id BIGSERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id),
    session_id VARCHAR(255),
    page_type VARCHAR(50), -- home, product, category, checkout
    page_id INTEGER, -- product_id, category_id, etc.
    referrer TEXT,
    platform VARCHAR(20), -- web, mobile_ios, mobile_android
    device_type VARCHAR(20), -- desktop, mobile, tablet
    ip_address VARCHAR(45),
    user_agent TEXT,
    viewed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_page_views_date ON page_views(viewed_at);
CREATE INDEX idx_page_views_product ON page_views(page_type, page_id);

-- ============================================
-- APP SETTINGS
-- ============================================

CREATE TABLE app_settings (
    setting_id SERIAL PRIMARY KEY,
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value TEXT,
    setting_type VARCHAR(20) CHECK (setting_type IN ('string', 'number', 'boolean', 'json')) DEFAULT 'string',
    description TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- TRIGGERS
-- ============================================

-- Update product stock on sale
CREATE OR REPLACE FUNCTION update_stock_on_sale()
RETURNS TRIGGER AS $$
BEGIN
    IF (SELECT track_inventory FROM products WHERE product_id = NEW.product_id) THEN
        IF NEW.variant_id IS NULL THEN
            UPDATE products
            SET current_stock = current_stock - NEW.quantity::INTEGER,
                updated_at = CURRENT_TIMESTAMP
            WHERE product_id = NEW.product_id;

            INSERT INTO inventory_log (product_id, movement_type, quantity_change, quantity_after, reference_type, reference_id)
            VALUES (
                NEW.product_id,
                'sale',
                -NEW.quantity::INTEGER,
                (SELECT current_stock FROM products WHERE product_id = NEW.product_id),
                'sale',
                NEW.sale_id
            );
        ELSE
            UPDATE product_variants
            SET current_stock = current_stock - NEW.quantity::INTEGER
            WHERE variant_id = NEW.variant_id;

            INSERT INTO inventory_log (product_id, variant_id, movement_type, quantity_change, quantity_after, reference_type, reference_id)
            VALUES (
                NEW.product_id,
                NEW.variant_id,
                'sale',
                -NEW.quantity::INTEGER,
                (SELECT current_stock FROM product_variants WHERE variant_id = NEW.variant_id),
                'sale',
                NEW.sale_id
            );
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_stock_on_sale
AFTER INSERT ON sale_items
FOR EACH ROW EXECUTE FUNCTION update_stock_on_sale();

-- Update customer stats
CREATE OR REPLACE FUNCTION update_customer_stats()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.customer_id IS NOT NULL AND NEW.order_status = 'completed' THEN
        UPDATE customers
        SET total_visits = total_visits + 1,
            total_spent = total_spent + NEW.total_amount,
            average_order_value = (total_spent + NEW.total_amount) / (total_visits + 1),
            last_visit_date = CURRENT_DATE,
            loyalty_points = loyalty_points + NEW.loyalty_points_earned - NEW.loyalty_points_redeemed,
            lifetime_points = lifetime_points + NEW.loyalty_points_earned,
            updated_at = CURRENT_TIMESTAMP
        WHERE customer_id = NEW.customer_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_customer_stats
AFTER INSERT ON sales
FOR EACH ROW EXECUTE FUNCTION update_customer_stats();

-- Update shift totals
CREATE OR REPLACE FUNCTION update_shift_totals()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.order_status = 'completed' AND NEW.shift_id IS NOT NULL THEN
        UPDATE shifts
        SET total_sales = total_sales + NEW.total_amount,
            total_transactions = total_transactions + 1
        WHERE shift_id = NEW.shift_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_shift_totals
AFTER INSERT ON sales
FOR EACH ROW EXECUTE FUNCTION update_shift_totals();

-- Auto-generate slugs
CREATE OR REPLACE FUNCTION generate_slug()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.slug IS NULL OR NEW.slug = '' THEN
        NEW.slug := lower(regexp_replace(
            regexp_replace(NEW.product_name, '[^a-zA-Z0-9\s-]', '', 'g'),
            '\s+', '-', 'g'
        )) || '-' || NEW.product_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_product_slug
BEFORE INSERT OR UPDATE ON products
FOR EACH ROW EXECUTE FUNCTION generate_slug();

-- Update timestamps
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_store_config_timestamp BEFORE UPDATE ON store_config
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

-- Low stock alert
CREATE VIEW v_low_stock_products AS
SELECT
    p.product_id,
    p.product_name,
    p.barcode,
    p.sku,
    c.category_name,
    p.current_stock,
    p.min_stock_level,
    p.supplier_name,
    p.location_code,
    p.selling_price * p.min_stock_level as reorder_value
FROM products p
LEFT JOIN categories c ON p.category_id = c.category_id
WHERE p.track_inventory = true
    AND p.current_stock <= p.min_stock_level
    AND p.is_active = true
ORDER BY p.current_stock ASC;

-- Today's sales summary
CREATE VIEW v_today_sales_summary AS
SELECT
    COUNT(*) as total_orders,
    SUM(total_amount) as total_sales,
    SUM(tax_amount) as total_tax,
    AVG(total_amount) as avg_order_value,
    SUM(CASE WHEN payment_method = 'cash' THEN total_amount ELSE 0 END) as cash_sales,
    SUM(CASE WHEN payment_method = 'card' THEN total_amount ELSE 0 END) as card_sales,
    SUM(CASE WHEN payment_method = 'mobile_money' THEN total_amount ELSE 0 END) as mobile_money_sales,
    SUM(CASE WHEN order_type = 'online' THEN total_amount ELSE 0 END) as online_sales,
    SUM(CASE WHEN order_type = 'mobile' THEN total_amount ELSE 0 END) as mobile_sales,
    SUM(CASE WHEN order_type = 'pos' THEN total_amount ELSE 0 END) as pos_sales
FROM sales
WHERE DATE(order_datetime) = CURRENT_DATE
    AND order_status = 'completed';

-- Top selling products (last 30 days)
CREATE VIEW v_top_products AS
SELECT
    p.product_id,
    p.product_name,
    p.barcode,
    p.sku,
    c.category_name,
    SUM(si.quantity) as total_qty_sold,
    COUNT(DISTINCT s.sale_id) as times_sold,
    SUM(si.line_total) as total_revenue,
    p.current_stock,
    p.selling_price,
    ROUND((SUM(si.line_total) - SUM(si.quantity * p.cost_price)), 2) as gross_profit
FROM products p
JOIN sale_items si ON p.product_id = si.product_id
JOIN sales s ON si.sale_id = s.sale_id
LEFT JOIN categories c ON p.category_id = c.category_id
WHERE s.order_datetime >= CURRENT_DATE - INTERVAL '30 days'
    AND s.order_status = 'completed'
GROUP BY p.product_id, p.product_name, p.barcode, p.sku, c.category_name, p.current_stock, p.selling_price
ORDER BY total_revenue DESC
LIMIT 20;

-- Profit analysis by day
CREATE VIEW v_profit_analysis AS
SELECT
    DATE(s.order_datetime) as sale_date,
    COUNT(*) as total_orders,
    SUM(si.line_total) as revenue,
    SUM(si.quantity * p.cost_price) as cost_of_goods,
    SUM(si.line_total) - SUM(si.quantity * p.cost_price) as gross_profit,
    ROUND(((SUM(si.line_total) - SUM(si.quantity * p.cost_price)) / NULLIF(SUM(si.line_total), 0) * 100), 2) as profit_margin_pct
FROM sales s
JOIN sale_items si ON s.sale_id = si.sale_id
JOIN products p ON si.product_id = p.product_id
WHERE s.order_status = 'completed'
GROUP BY DATE(s.order_datetime)
ORDER BY sale_date DESC;

-- Customer loyalty tiers
CREATE VIEW v_customer_loyalty_stats AS
SELECT
    loyalty_tier,
    COUNT(*) as customer_count,
    AVG(total_spent) as avg_lifetime_value,
    AVG(loyalty_points) as avg_points,
    SUM(total_spent) as total_revenue
FROM customers
WHERE is_active = true
GROUP BY loyalty_tier;

-- Online store performance
CREATE VIEW v_online_store_metrics AS
SELECT
    DATE(order_datetime) as order_date,
    order_type,
    COUNT(*) as total_orders,
    SUM(total_amount) as revenue,
    AVG(total_amount) as avg_order_value,
    SUM(CASE WHEN order_status = 'completed' THEN 1 ELSE 0 END) as completed_orders,
    SUM(CASE WHEN order_status = 'cancelled' THEN 1 ELSE 0 END) as cancelled_orders,
    ROUND(SUM(CASE WHEN order_status = 'completed' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) as completion_rate
FROM sales
WHERE order_type IN ('online', 'mobile')
    AND order_datetime >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(order_datetime), order_type
ORDER BY order_date DESC;

-- Delivery performance
CREATE VIEW v_delivery_performance AS
SELECT
    DATE(order_datetime) as delivery_date,
    delivery_status,
    COUNT(*) as total_deliveries,
    AVG(EXTRACT(EPOCH FROM (actual_delivery_time - order_datetime))/60) as avg_delivery_time_minutes,
    SUM(delivery_fee_amount) as total_delivery_fees
FROM sales
WHERE fulfillment_type = 'delivery'
    AND order_datetime >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(order_datetime), delivery_status
ORDER BY delivery_date DESC;

-- Product performance by platform
CREATE VIEW v_product_performance_by_platform AS
SELECT
    p.product_id,
    p.product_name,
    s.order_type,
    COUNT(DISTINCT s.sale_id) as total_orders,
    SUM(si.quantity) as total_qty_sold,
    SUM(si.line_total) as total_revenue
FROM products p
JOIN sale_items si ON p.product_id = si.product_id
JOIN sales s ON si.sale_id = s.sale_id
WHERE s.order_status = 'completed'
    AND s.order_datetime >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY p.product_id, p.product_name, s.order_type
ORDER BY total_revenue DESC;

-- ============================================
-- INITIAL SEED DATA
-- ============================================

-- Insert default store config
INSERT INTO store_config (
    store_name,
    slug,
    tax_rate,
    currency_code,
    online_store_enabled,
    pickup_enabled,
    delivery_enabled,
    business_hours
) VALUES (
    'My Convenience Store',
    'my-store',
    0.0000,
    'USD',
    true,
    true,
    true,
    '{"monday": {"open": "06:00", "close": "22:00"}, "tuesday": {"open": "06:00", "close": "22:00"}, "wednesday": {"open": "06:00", "close": "22:00"}, "thursday": {"open": "06:00", "close": "22:00"}, "friday": {"open": "06:00", "close": "22:00"}, "saturday": {"open": "07:00", "close": "23:00"}, "sunday": {"open": "07:00", "close": "21:00"}}'::jsonb
);

-- Insert default admin user
INSERT INTO users (
    username,
    email,
    password_hash,
    full_name,
    role,
    is_active,
    email_verified
) VALUES (
    'admin',
    'admin@store.com',
    '$2b$10$xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', -- Replace with actual hash
    'Store Administrator',
    'owner',
    true,
    true
);

-- Insert expense categories
INSERT INTO expense_categories (category_name, description) VALUES
('Rent & Utilities', 'Monthly rent, electricity, water, internet'),
('Salaries & Wages', 'Employee salaries and commissions'),
('Supplies', 'Office supplies, cleaning supplies, bags'),
('Equipment', 'POS equipment, shelving, refrigeration'),
('Marketing', 'Advertising, social media, promotions'),
('Maintenance', 'Repairs and maintenance'),
('Licenses & Permits', 'Business licenses and permits'),
('Insurance', 'Business insurance'),
('Transportation', 'Delivery vehicle costs, fuel'),
('Other', 'Miscellaneous expenses');

-- Insert default categories
INSERT INTO categories (category_name, slug, display_order, color_code, icon, show_on_storefront) VALUES
('Beverages', 'beverages', 1, '#FF6B6B', 'coffee', true),
('Snacks & Chips', 'snacks-chips', 2, '#4ECDC4', 'cookie', true),
('Groceries', 'groceries', 3, '#45B7D1', 'shopping-basket', true),
('Dairy & Eggs', 'dairy-eggs', 4, '#FFA07A', 'milk', true),
('Frozen Foods', 'frozen-foods', 5, '#98D8C8', 'snowflake', true),
('Bakery', 'bakery', 6, '#F7DC6F', 'bread-slice', true),
('Personal Care', 'personal-care', 7, '#F7B731', 'spray-can', true),
('Household', 'household', 8, '#5F27CD', 'home', true),
('Cigarettes & Tobacco', 'cigarettes-tobacco', 9, '#B33771', 'cigarette', true),
('Health & Pharmacy', 'health-pharmacy', 10, '#58D68D', 'pills', true),
('Pet Supplies', 'pet-supplies', 11, '#AF7AC5', 'paw', true),
('Automotive', 'automotive', 12, '#85929E', 'car', true),
('Stationery', 'stationery', 13, '#3498DB', 'pen', true),
('Electronics', 'electronics', 14, '#E74C3C', 'plug', true),
('Other', 'other', 99, '#95A5A6', 'box', true);

-- Insert app settings
INSERT INTO app_settings (setting_key, setting_value, setting_type, description) VALUES
('loyalty_points_per_dollar', '1', 'number', 'Points earned per dollar spent'),
('points_redemption_value', '0.01', 'number', 'Dollar value per point when redeeming'),
('min_points_for_redemption', '100', 'number', 'Minimum points required to redeem'),
('new_customer_welcome_points', '50', 'number', 'Bonus points for new customers'),
('order_number_prefix', 'ORD', 'string', 'Prefix for order numbers'),
('receipt_number_prefix', 'RCP', 'string', 'Prefix for receipt numbers'),
('low_stock_notification', 'true', 'boolean', 'Enable low stock notifications'),
('customer_app_version', '1.0.0', 'string', 'Latest mobile app version'),
('force_app_update', 'false', 'boolean', 'Force users to update app'),
('maintenance_mode', 'false', 'boolean', 'Enable maintenance mode for online store'),
('featured_products_count', '10', 'number', 'Number of featured products on homepage'),
('max_cart_items', '50', 'number', 'Maximum items allowed in cart'),
('session_timeout_minutes', '30', 'number', 'Session timeout for web/mobile apps');

-- ============================================
-- SAMPLE QUERIES FOR COMMON OPERATIONS
-- ============================================

-- Example: Get products for online store with images and reviews
/*
SELECT
    p.product_id,
    p.slug,
    p.product_name,
    p.short_description,
    p.selling_price,
    p.compare_at_price,
    p.current_stock,
    p.images,
    p.featured,
    p.is_new,
    c.category_name,
    c.slug as category_slug,
    COALESCE(AVG(pr.rating), 0) as avg_rating,
    COUNT(pr.review_id) as review_count
FROM products p
LEFT JOIN categories c ON p.category_id = c.category_id
LEFT JOIN product_reviews pr ON p.product_id = pr.product_id AND pr.status = 'approved'
WHERE p.is_active = true
    AND p.available_online = true
    AND p.current_stock > 0
GROUP BY p.product_id, c.category_name, c.slug
ORDER BY p.featured DESC, p.created_at DESC;
*/

-- Example: Get customer order history for mobile app
/*
SELECT
    s.sale_id,
    s.order_number,
    s.order_datetime,
    s.total_amount,
    s.order_status,
    s.payment_status,
    s.delivery_status,
    s.fulfillment_type,
    COUNT(si.sale_item_id) as item_count
FROM sales s
LEFT JOIN sale_items si ON s.sale_id = si.sale_id
WHERE s.customer_id = $customer_id
GROUP BY s.sale_id
ORDER BY s.order_datetime DESC
LIMIT 20;
*/

-- Example: Get active promotions applicable to cart
/*
SELECT
    p.*
FROM promotions p
WHERE p.is_active = true
    AND CURRENT_TIMESTAMP BETWEEN p.start_date AND p.end_date
    AND (p.usage_limit IS NULL OR p.current_usage_count < p.usage_limit)
    AND (p.applicable_platforms IS NULL OR 'mobile' = ANY(p.applicable_platforms))
ORDER BY p.discount_value DESC;
*/

-- Example: Calculate cart total with tax
/*
SELECT
    SUM(p.selling_price * ci.quantity) as subtotal,
    SUM(p.selling_price * ci.quantity * COALESCE(p.tax_rate, sc.tax_rate)) as tax_amount,
    SUM(p.selling_price * ci.quantity) + SUM(p.selling_price * ci.quantity * COALESCE(p.tax_rate, sc.tax_rate)) as total
FROM cart_items ci
JOIN products p ON ci.product_id = p.product_id
CROSS JOIN store_config sc
WHERE ci.user_id = $user_id;
*/