// Package tabletsync receives data pushed by tablets and stores it per branch.
package tabletsync

import "time"

// Batch is the body of POST /api/v1/sync. Every array is optional.
// Products is a pointer so that an absent key (nil) differs from an empty list (delete every product).
type Batch struct {
	DeviceID     string        `json:"device_id" binding:"required,max=64"`
	Settings     *Settings     `json:"settings"`
	Categories   []Category    `json:"categories"`
	Products     *[]Product    `json:"products"`
	Transactions []Transaction `json:"transactions"`
	Expenses     []Expense     `json:"expenses"`
}

// Money, quantities and basis points are stored as INT, hence the 2147483647 upper bound.

type Settings struct {
	WorkDaysPerWeek int      `json:"work_days_per_week" binding:"min=5,max=7"`
	ClosedDates     []string `json:"closed_dates" binding:"dive,datetime=2006-01-02"`
}

type Category struct {
	ID        string     `json:"id" binding:"required,uuid"`
	Name      string     `json:"name" binding:"required,max=255"`
	Active    bool       `json:"active"`
	CreatedAt time.Time  `json:"created_at" binding:"required"`
	UpdatedAt time.Time  `json:"updated_at" binding:"required"`
	DeletedAt *time.Time `json:"deleted_at"`
}

type Product struct {
	ID                    string     `json:"id" binding:"required,uuid"`
	CategoryID            string     `json:"category_id" binding:"required,uuid"`
	Name                  string     `json:"name" binding:"required,max=255"`
	SKU                   *string    `json:"sku" binding:"omitempty,max=100"`
	Price                 int64      `json:"price" binding:"min=0,max=2147483647"`
	Stock                 int64      `json:"stock" binding:"min=-2147483648,max=2147483647"`
	MinStock              int64      `json:"min_stock" binding:"min=0,max=2147483647"`
	Active                bool       `json:"active"`
	HPP                   *int64     `json:"hpp" binding:"omitempty,min=0,max=2147483647"`
	ElectricityPerPortion int64      `json:"electricity_per_portion" binding:"min=0,max=2147483647"`
	CreatedAt             time.Time  `json:"created_at" binding:"required"`
	UpdatedAt             time.Time  `json:"updated_at" binding:"required"`
	DeletedAt             *time.Time `json:"deleted_at"`
}

type Transaction struct {
	ID                 string     `json:"id" binding:"required,uuid"`
	ReceiptNo          string     `json:"receipt_no" binding:"required,max=100"`
	BusinessDate       string     `json:"business_date" binding:"required,datetime=2006-01-02"`
	OrderType          string     `json:"order_type" binding:"required,max=50"`
	PaymentMethod      string     `json:"payment_method" binding:"required,oneof=cash qris_manual"`
	Subtotal           int64      `json:"subtotal" binding:"min=0,max=2147483647"`
	TaxName            string     `json:"tax_name" binding:"max=50"`
	TaxRateBP          int64      `json:"tax_rate_bp" binding:"min=0,max=2147483647"`
	TaxInclusive       bool       `json:"tax_inclusive"`
	TaxAmount          int64      `json:"tax_amount" binding:"min=0,max=2147483647"`
	Total              int64      `json:"total" binding:"min=0,max=2147483647"`
	Received           int64      `json:"received" binding:"min=0,max=2147483647"`
	ChangeAmount       int64      `json:"change_amount" binding:"min=0,max=2147483647"`
	Status             string     `json:"status" binding:"required,oneof=completed void"`
	VoidReason         *string    `json:"void_reason"`
	VoidedAt           *time.Time `json:"voided_at"`
	DeliveryFee        *int64     `json:"delivery_fee" binding:"omitempty,min=0,max=2147483647"`
	DeliveryFeeCharged bool       `json:"delivery_fee_charged"`
	DeliveryCourier    *string    `json:"delivery_courier" binding:"omitempty,max=100"`
	CreatedAt          time.Time  `json:"created_at" binding:"required"`
	UpdatedAt          time.Time  `json:"updated_at" binding:"required"`
	Items              []Item     `json:"items" binding:"dive"`
}

type Item struct {
	ID          string    `json:"id" binding:"required,uuid"`
	ProductID   string    `json:"product_id" binding:"required,uuid"`
	ProductName string    `json:"product_name" binding:"required,max=255"`
	Price       int64     `json:"price" binding:"min=0,max=2147483647"`
	Qty         int64     `json:"qty" binding:"min=1,max=2147483647"`
	LineTotal   int64     `json:"line_total" binding:"min=0,max=2147483647"`
	HPP         *int64    `json:"hpp" binding:"omitempty,min=0,max=2147483647"`
	CreatedAt   time.Time `json:"created_at" binding:"required"`
	UpdatedAt   time.Time `json:"updated_at" binding:"required"`
}

type Expense struct {
	ID            string     `json:"id" binding:"required,uuid"`
	BusinessDate  string     `json:"business_date" binding:"required,datetime=2006-01-02"`
	Category      string     `json:"category" binding:"required,max=100"`
	Item          *string    `json:"item"`
	Note          *string    `json:"note"`
	Qty           *int64     `json:"qty" binding:"omitempty,min=1,max=2147483647"`
	Amount        int64      `json:"amount" binding:"min=0,max=2147483647"`
	PaymentSource string     `json:"payment_source" binding:"required,oneof=cash non_cash"`
	CostType      string     `json:"cost_type" binding:"required,oneof=variable fixed"`
	IsPLNBill     bool       `json:"is_pln_bill"`
	CreatedAt     time.Time  `json:"created_at" binding:"required"`
	UpdatedAt     time.Time  `json:"updated_at" binding:"required"`
	DeletedAt     *time.Time `json:"deleted_at"`
}

// Scope is the tenant a sync belongs to. Both ids come from the device token, never from the body.
type Scope struct {
	UMKMID, BranchID string
}

// Rejected reports one record that was not stored.
type Rejected struct {
	Entity string              `json:"entity"`
	ID     string              `json:"id"`
	Code   string              `json:"code"`
	Errors map[string][]string `json:"errors,omitempty"`
}

// Result is the response of POST /api/v1/sync. Accepted always has the keys
// categories, products, transactions and expenses.
type Result struct {
	Accepted map[string]int `json:"accepted"`
	Rejected []Rejected     `json:"rejected"`
	SyncedAt time.Time      `json:"synced_at"`
}
