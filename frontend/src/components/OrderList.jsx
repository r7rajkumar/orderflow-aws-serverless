import { useState, useEffect } from "react";
import { fetchOrders } from "../api/orders";

const STATUS_COLOUR = {
  PENDING:        "#f59e0b",
  CONFIRMED:      "#10b981",
  FAILED:         "#ef4444",
  PENDING_REVIEW: "#6366f1",
};

export default function OrderList({ refresh }) {
  const [orders, setOrders]   = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError]     = useState(null);

  useEffect(() => {
    setLoading(true);
    fetchOrders()
      .then(data => setOrders(data.orders || []))
      .catch(e   => setError(e.message))
      .finally(() => setLoading(false));
  }, [refresh]);

  if (loading) return <p className="muted">Loading orders…</p>;
  if (error)   return <p className="error">{error}</p>;
  if (!orders.length) return <p className="muted">No orders yet. Submit one above.</p>;

  return (
    <div className="card">
      <h2>Orders <span className="badge">{orders.length}</span></h2>
      <table>
        <thead>
          <tr>
            <th>Order ID</th><th>Customer</th><th>Total</th><th>Status</th><th>Created</th>
          </tr>
        </thead>
        <tbody>
          {orders.map(o => (
            <tr key={o.order_id}>
              <td><code>{o.order_id.slice(0, 8)}…</code></td>
              <td>{o.customer_name}</td>
              <td>${parseFloat(o.total || 0).toFixed(2)}</td>
              <td>
                <span className="status-pill" style={{ background: STATUS_COLOUR[o.status] || "#94a3b8" }}>
                  {o.status}
                </span>
              </td>
              <td>{new Date(o.created_at).toLocaleString("en-NZ")}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
