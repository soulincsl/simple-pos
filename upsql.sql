-- ============================================
-- Multi-Branch POS Database - Minimized
-- Web App | Mobile App | Store Frontend
-- ============================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================
-- ORGANIZATIONS & BRANCHES
-- ============================================

CREATE TABLE organizations (
    organization_id SERIAL PRIMARY KEY,
    organization_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    plan_type VARCHAR(20) CHECK (plan_type IN ('free', 'basic', 'pro', 'enterprise')) DEFAULT 'free',
    max_branches INTEGER DEFAULT 1,
    max_users INTEGER DEFAULT 3,
    max_products INTEGER DEFAULT 100,
    plan_expires_at DATE,
    online_store_enabled BOOLEAN DEFAULT false,
    mobile_app_enabled BOOLEAN DEFAULT false,
    logo_url VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE branches (
    branch_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    branch_code VARCHAR(20) UNIQUE NOT NULL,
    branch_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    address TEXT,
    city VARCHAR(100),
    phone VARCHAR(20),
    email VARCHAR(100),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    tax_rate DECIMAL(5,4) DEFAULT 0.0000,
    currency_code VARCHAR(3) DEFAULT 'USD',
    max_users INTEGER DEFAULT 5,
    current_users_count INTEGER DEFAULT 0,
    branch_type VARCHAR(20) CHECK (branch_type IN ('main', 'branch', 'warehouse')) DEFAULT 'branch',
    available_for_online_orders BOOLEAN DEFAULT true,
    pickup_enabled BOOLEAN DEFAULT true,
    delivery_enabled BOOLEAN DEFAULT false,
    delivery_fee DECIMAL(10,2) DEFAULT 0.00,
    business_hours JSONB,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_branches_org ON branches(organization_id);

-- ============================================
-- USERS & ACCESS
-- ============================================

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    pin_code VARCHAR(6),
    role VARCHAR(20) CHECK (role IN ('org_owner', 'org_admin', 'branch_manager', 'cashier', 'customer')) NOT NULL,
    default_branch_id INTEGER REFERENCES branches(branch_id),
    avatar_url VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    last_login TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE user_branch_access (
    access_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id) ON DELETE CASCADE,
    access_level VARCHAR(20) CHECK (access_level IN ('full', 'read_only', 'pos_only')) DEFAULT 'full',
    UNIQUE(user_id, branch_id)
);

CREATE TABLE api_tokens (
    token_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id),
    token_hash VARCHAR(255) UNIQUE NOT NULL,
    device_type VARCHAR(20) CHECK (device_type IN ('web', 'mobile_ios', 'mobile_android', 'pos')),
    device_id VARCHAR(255),
    fcm_token VARCHAR(255),
    expires_at TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_org ON users(organization_id);
CREATE INDEX idx_api_tokens_hash ON api_tokens(token_hash);

-- ============================================
-- SHIFTS
-- ============================================

CREATE TABLE shifts (
    shift_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    user_id INTEGER REFERENCES users(user_id) NOT NULL,
    shift_start TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    shift_end TIMESTAMP,
    starting_cash DECIMAL(10,2) DEFAULT 0.00,
    ending_cash DECIMAL(10,2),
    cash_difference DECIMAL(10,2),
    total_sales DECIMAL(12,2) DEFAULT 0.00,
    total_transactions INTEGER DEFAULT 0,
    status VARCHAR(20) CHECK (status IN ('open', 'closed')) DEFAULT 'open',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_shifts_branch ON shifts(branch_id);

-- ============================================
-- CATEGORIES & PRODUCTS
-- ============================================

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    category_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) NOT NULL,
    parent_category_id INTEGER REFERENCES categories(category_id),
    image_url VARCHAR(255),
    display_order INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    UNIQUE(organization_id, slug)
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    barcode VARCHAR(100),
    sku VARCHAR(50),
    slug VARCHAR(200),
    product_name VARCHAR(200) NOT NULL,
    description TEXT,
    category_id INTEGER REFERENCES categories(category_id),
    cost_price DECIMAL(10,2) DEFAULT 0.00,
    selling_price DECIMAL(10,2) NOT NULL,
    unit_of_measure VARCHAR(20) DEFAULT 'piece',
    track_inventory BOOLEAN DEFAULT true,
    global_stock INTEGER DEFAULT 0,
    min_stock_level INTEGER DEFAULT 5,
    brand VARCHAR(100),
    supplier_name VARCHAR(100),
    available_online BOOLEAN DEFAULT true,
    age_restricted BOOLEAN DEFAULT false,
    min_age INTEGER,
    tax_rate DECIMAL(5,4),
    images JSONB,
    has_variants BOOLEAN DEFAULT false,
    quick_sale BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(organization_id, barcode),
    UNIQUE(organization_id, sku)
);

CREATE TABLE product_variants (
    variant_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_sku VARCHAR(50),
    variant_name VARCHAR(100) NOT NULL,
    barcode VARCHAR(100),
    price_adjustment DECIMAL(10,2) DEFAULT 0.00,
    is_active BOOLEAN DEFAULT true
);

CREATE INDEX idx_products_org ON products(organization_id);
CREATE INDEX idx_products_barcode ON products(barcode);

-- ============================================
-- BRANCH INVENTORY
-- ============================================

CREATE TABLE branch_inventory (
    inventory_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_id INTEGER REFERENCES product_variants(variant_id),
    current_stock INTEGER DEFAULT 0,
    reserved_stock INTEGER DEFAULT 0,
    available_stock INTEGER GENERATED ALWAYS AS (current_stock - reserved_stock) STORED,
    min_stock_level INTEGER DEFAULT 5,
    location_code VARCHAR(20),
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(branch_id, product_id, variant_id)
);

CREATE TABLE stock_transfers (
    transfer_id SERIAL PRIMARY KEY,
    transfer_number VARCHAR(50) UNIQUE NOT NULL,
    from_branch_id INTEGER REFERENCES branches(branch_id),
    to_branch_id INTEGER REFERENCES branches(branch_id),
    status VARCHAR(20) CHECK (status IN ('pending', 'in_transit', 'received', 'cancelled')) DEFAULT 'pending',
    requested_by INTEGER REFERENCES users(user_id),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stock_transfer_items (
    transfer_item_id SERIAL PRIMARY KEY,
    transfer_id INTEGER REFERENCES stock_transfers(transfer_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    quantity_requested INTEGER NOT NULL,
    quantity_received INTEGER DEFAULT 0
);

CREATE TABLE inventory_log (
    log_id BIGSERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id),
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    movement_type VARCHAR(20) CHECK (movement_type IN ('purchase', 'sale', 'adjustment', 'return', 'transfer_in', 'transfer_out')) NOT NULL,
    quantity_change INTEGER NOT NULL,
    quantity_after INTEGER NOT NULL,
    reference_type VARCHAR(20),
    reference_id INTEGER,
    user_id INTEGER REFERENCES users(user_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_branch_inventory_branch ON branch_inventory(branch_id);
CREATE INDEX idx_inventory_log_branch ON inventory_log(branch_id);

-- ============================================
-- CUSTOMERS
-- ============================================

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    user_id INTEGER REFERENCES users(user_id),
    phone VARCHAR(20) NOT NULL,
    full_name VARCHAR(100),
    email VARCHAR(100),
    loyalty_tier VARCHAR(20) DEFAULT 'bronze',
    loyalty_points INTEGER DEFAULT 0,
    total_visits INTEGER DEFAULT 0,
    total_spent DECIMAL(12,2) DEFAULT 0.00,
    last_visit_date DATE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(organization_id, phone)
);

CREATE TABLE customer_addresses (
    address_id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(customer_id) ON DELETE CASCADE,
    address_line1 TEXT NOT NULL,
    city VARCHAR(100) NOT NULL,
    postal_code VARCHAR(20),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    is_default BOOLEAN DEFAULT false
);

CREATE INDEX idx_customers_org ON customers(organization_id);

-- ============================================
-- SALES
-- ============================================

CREATE TABLE sales (
    sale_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    order_number VARCHAR(50) UNIQUE NOT NULL,
    order_type VARCHAR(20) CHECK (order_type IN ('pos', 'online', 'mobile', 'phone')) NOT NULL,
    shift_id INTEGER REFERENCES shifts(shift_id),
    user_id INTEGER REFERENCES users(user_id) NOT NULL,
    customer_id INTEGER REFERENCES customers(customer_id),
    fulfillment_type VARCHAR(20) CHECK (fulfillment_type IN ('in_store', 'pickup', 'delivery')),
    delivery_address_id INTEGER REFERENCES customer_addresses(address_id),
    order_datetime TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    subtotal DECIMAL(10,2) NOT NULL,
    tax_amount DECIMAL(10,2) DEFAULT 0.00,
    discount_amount DECIMAL(10,2) DEFAULT 0.00,
    delivery_fee DECIMAL(10,2) DEFAULT 0.00,
    total_amount DECIMAL(10,2) NOT NULL,
    payment_method VARCHAR(20) CHECK (payment_method IN ('cash', 'card', 'mobile_money', 'wallet', 'cod')),
    payment_status VARCHAR(20) CHECK (payment_status IN ('pending', 'paid', 'refunded')) DEFAULT 'pending',
    amount_paid DECIMAL(10,2) DEFAULT 0.00,
    change_given DECIMAL(10,2) DEFAULT 0.00,
    loyalty_points_earned INTEGER DEFAULT 0,
    loyalty_points_redeemed INTEGER DEFAULT 0,
    order_status VARCHAR(20) CHECK (order_status IN ('pending', 'completed', 'cancelled', 'refunded')) DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE sale_items (
    sale_item_id SERIAL PRIMARY KEY,
    sale_id INTEGER REFERENCES sales(sale_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id),
    variant_id INTEGER REFERENCES product_variants(variant_id),
    product_name VARCHAR(200) NOT NULL,
    quantity DECIMAL(10,3) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(10,2) NOT NULL
);

CREATE INDEX idx_sales_branch ON sales(branch_id);
CREATE INDEX idx_sales_datetime ON sales(order_datetime);
CREATE INDEX idx_sale_items_sale ON sale_items(sale_id);

-- ============================================
-- SHOPPING CART
-- ============================================

CREATE TABLE cart_items (
    cart_item_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id) ON DELETE CASCADE,
    variant_id INTEGER REFERENCES product_variants(variant_id),
    preferred_branch_id INTEGER REFERENCES branches(branch_id),
    quantity INTEGER NOT NULL,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- PURCHASES & EXPENSES
-- ============================================

CREATE TABLE purchases (
    purchase_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    supplier_name VARCHAR(100) NOT NULL,
    invoice_number VARCHAR(50),
    purchase_date DATE DEFAULT CURRENT_DATE,
    total_amount DECIMAL(12,2) NOT NULL,
    payment_status VARCHAR(20) CHECK (payment_status IN ('paid', 'pending', 'partial')) DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE purchase_items (
    purchase_item_id SERIAL PRIMARY KEY,
    purchase_id INTEGER REFERENCES purchases(purchase_id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(product_id),
    quantity INTEGER NOT NULL,
    unit_cost DECIMAL(10,2) NOT NULL
);

CREATE TABLE expense_categories (
    expense_category_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    category_name VARCHAR(100) NOT NULL
);

CREATE TABLE expenses (
    expense_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    expense_category_id INTEGER REFERENCES expense_categories(expense_category_id),
    expense_date DATE DEFAULT CURRENT_DATE,
    amount DECIMAL(10,2) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- PROMOTIONS
-- ============================================

CREATE TABLE promotions (
    promotion_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    promotion_code VARCHAR(50),
    promotion_name VARCHAR(100) NOT NULL,
    discount_type VARCHAR(20) CHECK (discount_type IN ('percentage', 'fixed_amount', 'free_shipping')) NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    start_date TIMESTAMP NOT NULL,
    end_date TIMESTAMP NOT NULL,
    applicable_branches INTEGER[],
    usage_limit INTEGER,
    current_usage_count INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true
);

-- ============================================
-- NOTIFICATIONS
-- ============================================

CREATE TABLE notifications (
    notification_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    notification_type VARCHAR(50) NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_notifications_user ON notifications(user_id, is_read);

-- ============================================
-- SETTINGS
-- ============================================

CREATE TABLE system_settings (
    setting_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    setting_key VARCHAR(100) NOT NULL,
    setting_value TEXT,
    UNIQUE(organization_id, setting_key)
);

-- ============================================
-- TRIGGERS
-- ============================================

-- Update branch stock on sale
CREATE OR REPLACE FUNCTION update_branch_stock_on_sale()
RETURNS TRIGGER AS $$
DECLARE
    v_branch_id INTEGER;
BEGIN
    SELECT branch_id INTO v_branch_id FROM sales WHERE sale_id = NEW.sale_id;

    UPDATE branch_inventory
    SET current_stock = current_stock - NEW.quantity::INTEGER
    WHERE branch_id = v_branch_id
        AND product_id = NEW.product_id
        AND (variant_id = NEW.variant_id OR (variant_id IS NULL AND NEW.variant_id IS NULL));

    INSERT INTO inventory_log (branch_id, product_id, variant_id, movement_type, quantity_change, quantity_after, reference_type, reference_id)
    SELECT v_branch_id, NEW.product_id, NEW.variant_id, 'sale', -NEW.quantity::INTEGER, current_stock, 'sale', NEW.sale_id
    FROM branch_inventory WHERE branch_id = v_branch_id AND product_id = NEW.product_id;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_branch_stock_on_sale
AFTER INSERT ON sale_items
FOR EACH ROW EXECUTE FUNCTION update_branch_stock_on_sale();

-- Update customer stats
CREATE OR REPLACE FUNCTION update_customer_stats()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.customer_id IS NOT NULL AND NEW.order_status = 'completed' THEN
        UPDATE customers
        SET total_visits = total_visits + 1,
            total_spent = total_spent + NEW.total_amount,
            last_visit_date = CURRENT_DATE,
            loyalty_points = loyalty_points + NEW.loyalty_points_earned - NEW.loyalty_points_redeemed
        WHERE customer_id = NEW.customer_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_customer_stats
AFTER INSERT ON sales
FOR EACH ROW EXECUTE FUNCTION update_customer_stats();

-- Check organization limits
CREATE OR REPLACE FUNCTION check_organization_limits()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
    v_limit INTEGER;
BEGIN
    IF TG_TABLE_NAME = 'branches' THEN
        SELECT COUNT(*), o.max_branches INTO v_count, v_limit
        FROM branches b JOIN organizations o ON b.organization_id = o.organization_id
        WHERE b.organization_id = NEW.organization_id GROUP BY o.max_branches;
        IF v_count >= v_limit THEN
            RAISE EXCEPTION 'Branch limit reached';
        END IF;
    ELSIF TG_TABLE_NAME = 'products' THEN
        SELECT COUNT(*), o.max_products INTO v_count, v_limit
        FROM products p JOIN organizations o ON p.organization_id = o.organization_id
        WHERE p.organization_id = NEW.organization_id GROUP BY o.max_products;
        IF v_count >= v_limit THEN
            RAISE EXCEPTION 'Product limit reached';
        END IF;
    ELSIF TG_TABLE_NAME = 'users' THEN
        SELECT COUNT(*), o.max_users INTO v_count, v_limit
        FROM users u JOIN organizations o ON u.organization_id = o.organization_id
        WHERE u.organization_id = NEW.organization_id AND u.role != 'customer' GROUP BY o.max_users;
        IF v_count >= v_limit THEN
            RAISE EXCEPTION 'User limit reached';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_branch_limit BEFORE INSERT ON branches
FOR EACH ROW EXECUTE FUNCTION check_organization_limits();

CREATE TRIGGER trigger_check_product_limit BEFORE INSERT ON products
FOR EACH ROW EXECUTE FUNCTION check_organization_limits();

CREATE TRIGGER trigger_check_user_limit BEFORE INSERT ON users
FOR EACH ROW EXECUTE FUNCTION check_organization_limits();

-- Check branch user limit
CREATE OR REPLACE FUNCTION check_branch_user_limit()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
    v_limit INTEGER;
BEGIN
    IF TG_OP = 'INSERT' AND NEW.default_branch_id IS NOT NULL THEN
        SELECT current_users_count, max_users INTO v_count, v_limit
        FROM branches WHERE branch_id = NEW.default_branch_id;
        IF v_count >= v_limit THEN
            RAISE EXCEPTION 'Branch user limit reached';
        END IF;
        UPDATE branches SET current_users_count = current_users_count + 1
        WHERE branch_id = NEW.default_branch_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_branch_user_limit BEFORE INSERT ON users
FOR EACH ROW EXECUTE FUNCTION check_branch_user_limit();

-- Process stock transfer
CREATE OR REPLACE FUNCTION process_stock_transfer()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'received' AND OLD.status != 'received' THEN
        UPDATE branch_inventory bi
        SET current_stock = current_stock - sti.quantity_received
        FROM stock_transfer_items sti
        WHERE sti.transfer_id = NEW.transfer_id AND bi.product_id = sti.product_id AND bi.branch_id = NEW.from_branch_id;

        UPDATE branch_inventory bi
        SET current_stock = current_stock + sti.quantity_received
        FROM stock_transfer_items sti
        WHERE sti.transfer_id = NEW.transfer_id AND bi.product_id = sti.product_id AND bi.branch_id = NEW.to_branch_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_process_stock_transfer BEFORE UPDATE ON stock_transfers
FOR EACH ROW EXECUTE FUNCTION process_stock_transfer();

-- ============================================
-- VIEWS
-- ============================================

CREATE VIEW v_low_stock_by_branch AS
SELECT b.branch_id, b.branch_name, p.product_name, bi.current_stock, bi.min_stock_level
FROM branch_inventory bi
JOIN branches b ON bi.branch_id = b.branch_id
JOIN products p ON bi.product_id = p.product_id
WHERE bi.current_stock <= bi.min_stock_level;

CREATE VIEW v_branch_sales_summary AS
SELECT b.branch_id, b.branch_name, DATE(s.order_datetime) as date,
    COUNT(*) as orders, SUM(s.total_amount) as revenue
FROM sales s
JOIN branches b ON s.branch_id = b.branch_id
WHERE s.order_status = 'completed'
GROUP BY b.branch_id, b.branch_name, DATE(s.order_datetime);

CREATE VIEW v_organization_overview AS
SELECT o.organization_id, o.organization_name, o.plan_type,
    COUNT(DISTINCT b.branch_id) as total_branches,
    COUNT(DISTINCT u.user_id) as total_users,
    COUNT(DISTINCT p.product_id) as total_products
FROM organizations o
LEFT JOIN branches b ON o.organization_id = b.organization_id
LEFT JOIN users u ON o.organization_id = u.organization_id
LEFT JOIN products p ON o.organization_id = p.organization_id
GROUP BY o.organization_id;