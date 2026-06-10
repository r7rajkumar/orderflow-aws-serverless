import { useState } from "react";
import { createOrder } from "../api/orders";

const EMPTY_ITEM = { name: "", qty: 1, price: "" };

export default function OrderForm({ onSuccess }) {
  const [form, setForm]       = useState({ customer_name: "", customer_email: "" });
  const [items, setItems]     = useState([{ ...EMPTY_ITEM }]);
  const [loading, setLoading] = useState(false);
  const [error, setError]     = useState(null);

  const updateItem = (i, field, value) =>
    setItems(prev => prev.map((it, idx) => idx === i ? { ...it, [field]: value } : it));

  const addItem    = () => setItems(prev => [...prev, { ...EMPTY_ITEM }]);
  const removeItem = i  => setItems(prev => prev.filter((_, idx) => idx !== i));

  const total = items.reduce((s, i) => s + (parseFloat(i.price) || 0) * (parseInt(i.qty) || 0), 0);

  const handleSubmit = async () => {
    setError(null);
    setLoading(true);
    try {
      const payload = {
        ...form,
        items: items.map(i => ({
          name:  i.name,
          qty:   parseInt(i.qty),
          price: parseFloat(i.price),
        })),
      };
      const result = await createOrder(payload);
      onSuccess(result);
      setForm({ customer_name: "", customer_email: "" });
      setItems([{ ...EMPTY_ITEM }]);
    } catch (e) {
      setError(e.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="card">
      <h2>New Order</h2>
      <div className="field-row">
        <input
          placeholder="Customer name"
          value={form.customer_name}
          onChange={e => setForm(f => ({ ...f, customer_name: e.target.value }))}
        />
        <input
          placeholder="customer@email.com"
          type="email"
          value={form.customer_email}
          onChange={e => setForm(f => ({ ...f, customer_email: e.target.value }))}
        />
      </div>
      <h3>Items</h3>
      {items.map((item, i) => (
        <div key={i} className="item-row">
          <input
            placeholder="Product name"
            value={item.name}
            onChange={e => updateItem(i, "name", e.target.value)}
            className="item-name"
          />
          <input
            type="number" min="1" placeholder="Qty"
            value={item.qty}
            onChange={e => updateItem(i, "qty", e.target.value)}
            className="item-small"
          />
          <input
            type="number" min="0" step="0.01" placeholder="Price $"
            value={item.price}
            onChange={e => updateItem(i, "price", e.target.value)}
            className="item-small"
          />
          {items.length > 1 && (
            <button className="btn-remove" onClick={() => removeItem(i)}>✕</button>
          )}
        </div>
      ))}
      <button className="btn-add" onClick={addItem}>+ Add item</button>
      <div className="total">Total: <strong>${total.toFixed(2)}</strong></div>
      {error && <div className="error">{error}</div>}
      <button
        className="btn-primary"
        onClick={handleSubmit}
        disabled={loading || !form.customer_name || !form.customer_email}
      >
        {loading ? "Submitting..." : "Submit Order"}
      </button>
    </div>
  );
}
