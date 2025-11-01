-- ============================================
-- Universal Multi-Business POS Database
-- Retail | Food & Beverage | Services | E-commerce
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
    business_type VARCHAR(50) CHECK (business_type IN (
        'restaurant', 'cafe', 'home_food', 'bakery', 'catering', 'hotel_fb', 'grocer', 'b2b_wholesale',
        'salon', 'laundry', 'professional_service', 'pet_grooming', 'hotel_booking', 'education', 'printing', 'rental', 'tour_travel', 'ticketing',
        'ecommerce', 'fashion', 'pharmacy', 'electronics', 'digital_products', 'popup_store', 'personal_shopping', 'jewelry', 'religious'
    )) NOT NULL,
    plan_type VARCHAR(20) CHECK (plan_type IN ('free', 'basic', 'pro', 'enterprise')) DEFAULT 'free',
    max_branches INTEGER DEFAULT 1,
    max_users INTEGER DEFAULT 3,
    max_items INTEGER DEFAULT 100, -- Products/Services/Menu Items
    plan_expires_at DATE,
    features_enabled JSONB DEFAULT '{}'::jsonb, -- {online_ordering, delivery, booking, subscription, etc}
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
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    tax_rate DECIMAL(5,4) DEFAULT 0.0000,
    currency_code VARCHAR(3) DEFAULT 'USD',
    max_users INTEGER DEFAULT 5,
    current_users_count INTEGER DEFAULT 0,

    -- Business-specific settings
    accepts_walk_in BOOLEAN DEFAULT true, -- For restaurants, salons, etc
    accepts_reservations BOOLEAN DEFAULT false, -- For restaurants, hotels, services
    accepts_online_orders BOOLEAN DEFAULT false, -- For food, retail, ecommerce
    offers_delivery BOOLEAN DEFAULT false,
    offers_pickup BOOLEAN DEFAULT true,
    delivery_fee DECIMAL(10,2) DEFAULT 0.00,
    delivery_radius_km DECIMAL(10,2),
    min_order_amount DECIMAL(10,2) DEFAULT 0.00,

    business_hours JSONB,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_branches_org ON branches(organization_id);
CREATE INDEX idx_branches_type ON branches(organization_id) WHERE is_active = true;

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
    role VARCHAR(20) CHECK (role IN ('org_owner', 'org_admin', 'branch_manager', 'staff', 'customer')) NOT NULL,
    default_branch_id INTEGER REFERENCES branches(branch_id),
    commission_rate DECIMAL(5,2), -- For staff commissions
    avatar_url VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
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
    token_hash VARCHAR(255) UNIQUE NOT NULL,
    device_type VARCHAR(20) CHECK (device_type IN ('web', 'mobile_ios', 'mobile_android', 'pos')),
    device_id VARCHAR(255),
    expires_at TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_org ON users(organization_id);

-- ============================================
-- SHIFTS (For POS/Staff tracking)
-- ============================================

CREATE TABLE shifts (
    shift_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    user_id INTEGER REFERENCES users(user_id) NOT NULL,
    shift_start TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    shift_end TIMESTAMP,
    starting_cash DECIMAL(10,2) DEFAULT 0.00,
    ending_cash DECIMAL(10,2),
    total_sales DECIMAL(12,2) DEFAULT 0.00,
    total_orders INTEGER DEFAULT 0,
    status VARCHAR(20) CHECK (status IN ('open', 'closed')) DEFAULT 'open',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- CATEGORIES
-- ============================================

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    category_name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) NOT NULL,
    category_type VARCHAR(20) CHECK (category_type IN ('product', 'service', 'menu', 'rental', 'ticket')) DEFAULT 'product',
    parent_category_id INTEGER REFERENCES categories(category_id),
    image_url VARCHAR(255),
    display_order INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    UNIQUE(organization_id, slug)
);

CREATE INDEX idx_categories_org ON categories(organization_id);

-- ============================================
-- ITEMS (Universal: Products/Services/Menu/Rentals)
-- ============================================

CREATE TABLE items (
    item_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    item_code VARCHAR(100), -- Barcode/SKU/Service Code
    slug VARCHAR(200),
    item_name VARCHAR(200) NOT NULL,
    description TEXT,
    category_id INTEGER REFERENCES categories(category_id),

    item_type VARCHAR(20) CHECK (item_type IN ('product', 'service', 'menu', 'rental', 'ticket', 'subscription', 'digital')) NOT NULL,

    -- Pricing
    cost_price DECIMAL(10,2) DEFAULT 0.00,
    selling_price DECIMAL(10,2) NOT NULL,
    rental_price_per_hour DECIMAL(10,2), -- For rentals
    rental_price_per_day DECIMAL(10,2),
    subscription_price_monthly DECIMAL(10,2), -- For subscriptions

    -- Service-specific
    service_duration_minutes INTEGER, -- For bookable services
    max_bookings_per_slot INTEGER DEFAULT 1,

    -- Inventory (for products only)
    track_inventory BOOLEAN DEFAULT false,
    global_stock INTEGER DEFAULT 0,

    -- Food-specific
    preparation_time_minutes INTEGER, -- For food items
    is_available BOOLEAN DEFAULT true, -- For menu items that may run out

    -- Attributes
    brand VARCHAR(100),
    supplier_name VARCHAR(100),
    tax_rate DECIMAL(5,4),
    requires_prescription BOOLEAN DEFAULT false, -- For pharmacy
    age_restricted BOOLEAN DEFAULT false,
    min_age INTEGER,

    -- Media
    images JSONB,
    has_variants BOOLEAN DEFAULT false,

    -- Status
    available_online BOOLEAN DEFAULT true,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(organization_id, item_code)
);

CREATE TABLE item_variants (
    variant_id SERIAL PRIMARY KEY,
    item_id INTEGER REFERENCES items(item_id) ON DELETE CASCADE,
    variant_name VARCHAR(100) NOT NULL, -- Size, Color, Flavor, etc
    variant_code VARCHAR(50),
    price_adjustment DECIMAL(10,2) DEFAULT 0.00,
    is_active BOOLEAN DEFAULT true
);

CREATE INDEX idx_items_org ON items(organization_id);
CREATE INDEX idx_items_code ON items(item_code);
CREATE INDEX idx_items_type ON items(item_type);

-- ============================================
-- BRANCH INVENTORY
-- ============================================

CREATE TABLE branch_inventory (
    inventory_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) ON DELETE CASCADE,
    item_id INTEGER REFERENCES items(item_id) ON DELETE CASCADE,
    variant_id INTEGER REFERENCES item_variants(variant_id),
    current_stock INTEGER DEFAULT 0,
    reserved_stock INTEGER DEFAULT 0,
    available_stock INTEGER GENERATED ALWAYS AS (current_stock - reserved_stock) STORED,
    min_stock_level INTEGER DEFAULT 5,
    location_code VARCHAR(20),
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(branch_id, item_id, variant_id)
);

CREATE TABLE inventory_log (
    log_id BIGSERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id),
    item_id INTEGER REFERENCES items(item_id),
    variant_id INTEGER REFERENCES item_variants(variant_id),
    movement_type VARCHAR(20) CHECK (movement_type IN ('purchase', 'sale', 'adjustment', 'return', 'transfer_in', 'transfer_out', 'waste')) NOT NULL,
    quantity_change INTEGER NOT NULL,
    reference_id INTEGER,
    user_id INTEGER REFERENCES users(user_id),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_branch_inventory ON branch_inventory(branch_id, item_id);

-- ============================================
-- CUSTOMERS
-- ============================================

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    user_id INTEGER REFERENCES users(user_id), -- Link to user account
    phone VARCHAR(20) NOT NULL,
    full_name VARCHAR(100),
    email VARCHAR(100),
    date_of_birth DATE,

    -- Loyalty
    loyalty_points INTEGER DEFAULT 0,
    membership_tier VARCHAR(20) DEFAULT 'regular',

    -- Stats
    total_visits INTEGER DEFAULT 0,
    total_spent DECIMAL(12,2) DEFAULT 0.00,
    last_visit_date DATE,

    -- Preferences
    allergies TEXT, -- For food businesses
    preferences JSONB, -- Flexible storage for any business type

    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(organization_id, phone)
);

CREATE TABLE customer_addresses (
    address_id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(customer_id) ON DELETE CASCADE,
    address_line1 TEXT NOT NULL,
    city VARCHAR(100),
    postal_code VARCHAR(20),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    is_default BOOLEAN DEFAULT false
);

-- ============================================
-- ORDERS (Universal: Sales/Bookings/Reservations)
-- ============================================

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    order_number VARCHAR(50) UNIQUE NOT NULL,
    order_type VARCHAR(20) CHECK (order_type IN ('sale', 'booking', 'reservation', 'rental', 'subscription')) NOT NULL,
    source_channel VARCHAR(20) CHECK (source_channel IN ('pos', 'online', 'mobile', 'phone', 'walk_in')) NOT NULL,

    shift_id INTEGER REFERENCES shifts(shift_id),
    user_id INTEGER REFERENCES users(user_id) NOT NULL, -- Staff who created order
    customer_id INTEGER REFERENCES customers(customer_id),

    -- Fulfillment
    fulfillment_type VARCHAR(20) CHECK (fulfillment_type IN ('in_store', 'pickup', 'delivery', 'dine_in', 'takeaway', 'appointment')),
    delivery_address_id INTEGER REFERENCES customer_addresses(address_id),

    -- Scheduling (for bookings/reservations/rentals)
    scheduled_datetime TIMESTAMP, -- When service is scheduled or rental starts
    scheduled_end_datetime TIMESTAMP, -- When rental ends
    duration_minutes INTEGER, -- Service duration

    -- Amounts
    order_datetime TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    subtotal DECIMAL(10,2) NOT NULL,
    tax_amount DECIMAL(10,2) DEFAULT 0.00,
    discount_amount DECIMAL(10,2) DEFAULT 0.00,
    service_charge DECIMAL(10,2) DEFAULT 0.00, -- For restaurants, hotels
    delivery_fee DECIMAL(10,2) DEFAULT 0.00,
    tip_amount DECIMAL(10,2) DEFAULT 0.00,
    total_amount DECIMAL(10,2) NOT NULL,

    -- Payment
    payment_method VARCHAR(20) CHECK (payment_method IN ('cash', 'card', 'mobile_money', 'wallet', 'bank_transfer')),
    payment_status VARCHAR(20) CHECK (payment_status IN ('pending', 'paid', 'partial', 'refunded')) DEFAULT 'pending',
    amount_paid DECIMAL(10,2) DEFAULT 0.00,

    -- Loyalty
    loyalty_points_earned INTEGER DEFAULT 0,
    loyalty_points_redeemed INTEGER DEFAULT 0,

    -- Status
    order_status VARCHAR(20) CHECK (order_status IN ('pending', 'confirmed', 'preparing', 'ready', 'completed', 'cancelled', 'no_show')) DEFAULT 'pending',

    -- Additional info
    table_number VARCHAR(20), -- For restaurants
    room_number VARCHAR(20), -- For hotels
    guest_count INTEGER, -- For restaurants/hotels
    special_instructions TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id) ON DELETE CASCADE,
    item_id INTEGER REFERENCES items(item_id),
    variant_id INTEGER REFERENCES item_variants(variant_id),
    item_name VARCHAR(200) NOT NULL,
    quantity DECIMAL(10,3) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(10,2) NOT NULL,

    -- Service-specific
    assigned_staff_id INTEGER REFERENCES users(user_id), -- For service appointments
    service_status VARCHAR(20) CHECK (service_status IN ('pending', 'in_progress', 'completed', 'cancelled')),

    -- Food-specific
    modifiers JSONB, -- {extra_cheese, no_onions, etc}
    cooking_status VARCHAR(20) CHECK (cooking_status IN ('pending', 'preparing', 'ready', 'served')),

    notes TEXT
);

CREATE INDEX idx_orders_branch ON orders(branch_id);
CREATE INDEX idx_orders_datetime ON orders(order_datetime);
CREATE INDEX idx_orders_scheduled ON orders(scheduled_datetime) WHERE scheduled_datetime IS NOT NULL;
CREATE INDEX idx_order_items ON order_items(order_id);

-- ============================================
-- TABLES (For Restaurant/Cafe)
-- ============================================

CREATE TABLE tables (
    table_id SERIAL PRIMARY KEY,
    branch_id INTEGER REFERENCES branches(branch_id) ON DELETE CASCADE,
    table_number VARCHAR(20) NOT NULL,
    table_name VARCHAR(50),
    seating_capacity INTEGER NOT NULL,
    table_status VARCHAR(20) CHECK (table_status IN ('available', 'occupied', 'reserved', 'cleaning')) DEFAULT 'available',
    is_active BOOLEAN DEFAULT true,
    UNIQUE(branch_id, table_number)
);

-- ============================================
-- APPOINTMENTS/BOOKINGS
-- ============================================

CREATE TABLE appointments (
    appointment_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id) ON DELETE CASCADE,
    branch_id INTEGER REFERENCES branches(branch_id) NOT NULL,
    customer_id INTEGER REFERENCES customers(customer_id),
    assigned_staff_id INTEGER REFERENCES users(user_id),
    appointment_datetime TIMESTAMP NOT NULL,
    duration_minutes INTEGER NOT NULL,
    appointment_type VARCHAR(50), -- haircut, massage, consultation, etc
    status VARCHAR(20) CHECK (status IN ('scheduled', 'confirmed', 'in_progress', 'completed', 'cancelled', 'no_show')) DEFAULT 'scheduled',
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_appointments_datetime ON appointments(appointment_datetime);
CREATE INDEX idx_appointments_staff ON appointments(assigned_staff_id, appointment_datetime);

-- ============================================
-- RENTALS (For Equipment/Vehicle/Space Rental)
-- ============================================

CREATE TABLE rentals (
    rental_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id) ON DELETE CASCADE,
    item_id INTEGER REFERENCES items(item_id) NOT NULL,
    customer_id INTEGER REFERENCES customers(customer_id),
    rental_start TIMESTAMP NOT NULL,
    rental_end TIMESTAMP NOT NULL,
    actual_return_datetime TIMESTAMP,
    rental_status VARCHAR(20) CHECK (rental_status IN ('reserved', 'active', 'returned', 'overdue', 'cancelled')) DEFAULT 'reserved',
    deposit_amount DECIMAL(10,2),
    late_fee DECIMAL(10,2) DEFAULT 0.00,
    damage_fee DECIMAL(10,2) DEFAULT 0.00,
    notes TEXT
);

-- ============================================
-- SUBSCRIPTIONS (For Meal Plans/Memberships)
-- ============================================

CREATE TABLE subscriptions (
    subscription_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    customer_id INTEGER REFERENCES customers(customer_id) NOT NULL,
    item_id INTEGER REFERENCES items(item_id), -- Subscription plan
    subscription_type VARCHAR(50) NOT NULL, -- meal_plan, membership, service_package
    billing_cycle VARCHAR(20) CHECK (billing_cycle IN ('daily', 'weekly', 'monthly', 'yearly')) DEFAULT 'monthly',
    price DECIMAL(10,2) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    next_billing_date DATE,
    status VARCHAR(20) CHECK (status IN ('active', 'paused', 'cancelled', 'expired')) DEFAULT 'active',
    auto_renew BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- TICKETS (For Events/Tours/Transportation)
-- ============================================

CREATE TABLE tickets (
    ticket_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    ticket_code VARCHAR(50) UNIQUE NOT NULL,
    order_id INTEGER REFERENCES orders(order_id),
    customer_id INTEGER REFERENCES customers(customer_id),
    event_name VARCHAR(200),
    event_datetime TIMESTAMP,
    venue VARCHAR(200),
    seat_number VARCHAR(50),
    ticket_status VARCHAR(20) CHECK (ticket_status IN ('active', 'used', 'cancelled', 'expired')) DEFAULT 'active',
    qr_code TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- SHOPPING CART
-- ============================================

CREATE TABLE cart_items (
    cart_item_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    item_id INTEGER REFERENCES items(item_id) ON DELETE CASCADE,
    variant_id INTEGER REFERENCES item_variants(variant_id),
    quantity INTEGER NOT NULL,
    modifiers JSONB, -- For food customizations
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
    payment_status VARCHAR(20) DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE purchase_items (
    purchase_item_id SERIAL PRIMARY KEY,
    purchase_id INTEGER REFERENCES purchases(purchase_id) ON DELETE CASCADE,
    item_id INTEGER REFERENCES items(item_id),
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
    discount_type VARCHAR(20) CHECK (discount_type IN ('percentage', 'fixed_amount', 'free_item')) NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    start_date TIMESTAMP NOT NULL,
    end_date TIMESTAMP NOT NULL,
    applicable_branches INTEGER[],
    min_order_amount DECIMAL(10,2) DEFAULT 0.00,
    usage_limit INTEGER,
    is_active BOOLEAN DEFAULT true
);

-- ============================================
-- REVIEWS & RATINGS
-- ============================================

CREATE TABLE reviews (
    review_id SERIAL PRIMARY KEY,
    organization_id INTEGER REFERENCES organizations(organization_id) ON DELETE CASCADE,
    customer_id INTEGER REFERENCES customers(customer_id),
    order_id INTEGER REFERENCES orders(order_id),
    item_id INTEGER REFERENCES items(item_id),
    staff_id INTEGER REFERENCES users(user_id), -- For service reviews
    rating INTEGER CHECK (rating BETWEEN 1 AND 5) NOT NULL,
    review_text TEXT,
    status VARCHAR(20) CHECK (status IN ('pending', 'approved', 'rejected')) DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- NOTIFICATIONS
-- ============================================

CREATE TABLE notifications (
    notification_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    notification_type VARCHAR(50),
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- SYSTEM SETTINGS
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

-- Update inventory on order
CREATE OR REPLACE FUNCTION update_inventory_on_order()
RETURNS TRIGGER AS $$
DECLARE
    v_branch_id INTEGER;
    v_track_inventory BOOLEAN;
BEGIN
    SELECT branch_id INTO v_branch_id FROM orders WHERE order_id = NEW.order_id;
    SELECT track_inventory INTO v_track_inventory FROM items WHERE item_id = NEW.item_id;

    IF v_track_inventory THEN
        UPDATE branch_inventory
        SET current_stock = current_stock - NEW.quantity::INTEGER
        WHERE branch_id = v_branch_id AND item_id = NEW.item_id
            AND (variant_id = NEW.variant_id OR (variant_id IS NULL AND NEW.variant_id IS NULL));
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_inventory_on_order
AFTER INSERT ON order_items
FOR EACH ROW EXECUTE FUNCTION update_inventory_on_order();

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
AFTER INSERT ON orders
FOR EACH ROW EXECUTE FUNCTION update_customer_stats();

-- Check organization limits
CREATE OR REPLACE FUNCTION check_org_limits()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
    v_limit INTEGER;
BEGIN
    IF TG_TABLE_NAME = 'items' THEN
        SELECT COUNT(*), o.max_items INTO v_count, v_limit
        FROM items i JOIN organizations o ON i.organization_id = o.organization_id
        WHERE i.organization_id = NEW.organization_id GROUP BY o.max_items;
        IF v_count >= v_limit THEN RAISE EXCEPTION 'Item limit reached'; END IF;
    ELSIF TG_TABLE_NAME = 'users' THEN
        SELECT COUNT(*), o.max_users INTO v_count, v_limit
        FROM users u JOIN organizations o ON u.organization_id = o.organization_id
        WHERE u.organization_id = NEW.organization_id AND u.role != 'customer' GROUP BY o.max_users;
        IF v_count >= v_limit THEN RAISE EXCEPTION 'User limit reached'; END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_item_limit BEFORE INSERT ON items
FOR EACH ROW EXECUTE FUNCTION check_org_limits();

CREATE TRIGGER trigger_check_user_limit BEFORE INSERT ON users
FOR EACH ROW EXECUTE FUNCTION check_org_limits();

-- ============================================
-- VIEWS
-- ============================================

CREATE VIEW v_low_stock AS
SELECT b.branch_name, i.item_name, bi.current_stock, bi.min_stock_level
FROM branch_inventory bi
JOIN branches b ON bi.branch_id = b.branch_id
JOIN items i ON bi.item_id = i.item_id
WHERE bi.current_stock <= bi.min_stock_level AND i.track_inventory = true;

CREATE VIEW v_branch_revenue AS
SELECT b.branch_id, b.branch_name, DATE(o.order_datetime) as date,
    COUNT(*) as total_orders, SUM(o.total_amount) as revenue
FROM orders o
JOIN branches b ON o.branch_id = b.branch_id
WHERE o.order_status = 'completed'
GROUP BY b.branch_id, b.branch_name, DATE(o.order_datetime);

CREATE VIEW v_staff_performance AS
SELECT u.user_id, u.full_name, b.branch_name,
    COUNT(o.order_id) as total_orders,
    SUM(o.total_amount) as total_revenue,
    AVG(o.total_amount) as avg_order_value
FROM users u
JOIN branches b ON u.default_branch_id = b.branch_id
LEFT JOIN orders o ON u.user_id = o.user_id AND o.order_status = 'completed'
WHERE u.role = 'staff'
GROUP BY u.user_id, u.full_name, b.branch_name;