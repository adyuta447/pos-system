//go:build integration

package pos

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/google/uuid"

	"pos-system/backend/internal/modules/tabletsync"
	"pos-system/backend/internal/platform/testdb"
)

func TestTransactionsReturnDeliveryAndHPP(t *testing.T) {
	db := testdb.Open(t)
	f := testdb.Seed(t, db)
	ts := time.Date(2026, 12, 11, 3, 0, 0, 0, time.UTC)
	cat, prod := uuid.NewString(), uuid.NewString()
	fee, courier, hpp := int64(8000), "GoSend", int64(11000)
	products := []tabletsync.Product{{ID: prod, CategoryID: cat, Name: "Nasi Ayam", Price: 20000, Stock: 12, MinStock: 5,
		Active: true, CreatedAt: ts, UpdatedAt: ts}}
	delivered := tabletsync.Transaction{
		ID: uuid.NewString(), ReceiptNo: "INV-001", BusinessDate: "2026-12-11", OrderType: "Delivery", PaymentMethod: "cash",
		Subtotal: 20000, Total: 28000, Received: 30000, ChangeAmount: 2000, Status: "completed",
		DeliveryFee: &fee, DeliveryFeeCharged: true, DeliveryCourier: &courier, CreatedAt: ts, UpdatedAt: ts,
		Items: []tabletsync.Item{
			{ID: uuid.NewString(), ProductID: prod, ProductName: "Nasi Ayam", Price: 20000, Qty: 1, LineTotal: 20000, HPP: &hpp, CreatedAt: ts, UpdatedAt: ts},
			{ID: uuid.NewString(), ProductID: prod, ProductName: "Nasi Ayam", Price: 0, Qty: 1, LineTotal: 0, CreatedAt: ts.Add(time.Second), UpdatedAt: ts.Add(time.Second)},
		},
	}
	plain := tabletsync.Transaction{
		ID: uuid.NewString(), ReceiptNo: "INV-002", BusinessDate: "2026-12-10", OrderType: "Dine in", PaymentMethod: "cash",
		Subtotal: 20000, Total: 20000, Received: 20000, Status: "completed", CreatedAt: ts, UpdatedAt: ts,
		Items: []tabletsync.Item{{ID: uuid.NewString(), ProductID: prod, ProductName: "Nasi Ayam", Price: 20000, Qty: 1, LineTotal: 20000, CreatedAt: ts, UpdatedAt: ts}},
	}
	res, err := tabletsync.NewPGStore(db).Apply(context.Background(),
		tabletsync.Scope{UMKMID: f.UMKMID, BranchID: f.BranchA},
		tabletsync.Batch{
			DeviceID:     "d",
			Categories:   []tabletsync.Category{{ID: cat, Name: "Makanan", Active: true, CreatedAt: ts, UpdatedAt: ts}},
			Products:     &products,
			Transactions: []tabletsync.Transaction{delivered, plain},
		}, nil)
	if err != nil || len(res.Rejected) != 0 {
		t.Fatalf("sync: err=%v rejected=%+v", err, res.Rejected)
	}

	s := NewPGStore(db)
	ids := []string{f.UMKMID}

	got, err := s.GetTransaction(context.Background(), ids, delivered.ID)
	if err != nil {
		t.Fatal(err)
	}
	if got.DeliveryFee == nil || *got.DeliveryFee != 8000 || !got.DeliveryFeeCharged || got.DeliveryCourier == nil || *got.DeliveryCourier != "GoSend" {
		t.Fatalf("delivery fields: fee=%v charged=%v courier=%v", got.DeliveryFee, got.DeliveryFeeCharged, got.DeliveryCourier)
	}
	if len(got.Items) != 2 {
		t.Fatalf("items = %d", len(got.Items))
	}
	if got.Items[0].HPP == nil || *got.Items[0].HPP != 11000 || got.Items[1].HPP != nil {
		t.Fatalf("item hpp: %v %v", got.Items[0].HPP, got.Items[1].HPP)
	}

	noDelivery, err := s.GetTransaction(context.Background(), ids, plain.ID)
	if err != nil {
		t.Fatal(err)
	}
	if noDelivery.DeliveryFee != nil || noDelivery.DeliveryFeeCharged || noDelivery.DeliveryCourier != nil || noDelivery.Items[0].HPP != nil {
		t.Fatalf("expected null delivery and hpp: %+v", noDelivery)
	}

	list, total, err := s.ListTransactions(context.Background(), ListFilter{UMKMIDs: ids, Limit: 10})
	if err != nil || total != 2 || len(list) != 2 {
		t.Fatalf("list: total=%d err=%v", total, err)
	}
	for _, tx := range list {
		if tx.ID == delivered.ID && (tx.DeliveryFee == nil || *tx.DeliveryFee != 8000 || !tx.DeliveryFeeCharged || tx.DeliveryCourier == nil) {
			t.Fatalf("list must carry delivery fields: %+v", tx)
		}
	}

	if _, err := s.GetTransaction(context.Background(), []string{uuid.NewString()}, delivered.ID); !errors.Is(err, ErrNotFound) {
		t.Fatalf("foreign umkm: %v", err)
	}
}
