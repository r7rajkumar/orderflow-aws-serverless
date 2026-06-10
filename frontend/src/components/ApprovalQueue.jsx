import { useState, useEffect } from "react";
import { fetchPendingApprovals, reviewOrder } from "../api/orders";

export default function ApprovalQueue({ refresh }) {
  const [orders, setOrders]       = useState([]);
  const [loading, setLoading]     = useState(true);
  const [error, setError]         = useState(null);
  const [acting, setActing]       = useState(null);
  const [notes, setNotes]         = useState({});

  const load = () => {
    setLoading(true);
    setError(null);
    fetchPendingApprovals()
      .then(data => setOrders(data.orders || []))
      .catch(e => setError(e.message))
      .finally(() => setLoading(false));
  };

  useEffect(load, [refresh]);

  const handleReview = async (order, action) => {
    setActing(order.order_id);
    setError(null);
    try {
      await reviewOrder({
        order_id:   order.order_id,
        created_at: order.created_at,
        action,
        note:       notes[order.order_id] || "",
      });
      setOrders(prev => prev.filter(o => o.order_id !== order.order_id));
    } catch (e) {
      setError(e.message);
    } finally {
      setActing(null);
    }
  };

  if (loading) return <p className="muted">Loading approval queue…</p>;
  if (error && !orders.length) return <p className="error">{error}</p>;

  if (!orders.length) {
    return (
      <div className="card">
        <h2>Approval Queue</h2>
        <p className="muted">No orders waiting for review.</p>
        <p className="muted hint">High-value orders (total &gt; $10,000) appear here.</p>
      </div>
    );
  }

  return (
    <div className="card">
      <h2>Approval Queue <span className="badge">{orders.length}</span></h2>
      {error && <p className="error">{error}</p>}

      <div className="approval-list">
        {orders.map(order => (
          <div key={order.order_id} className="approval-card">
            <div className="approval-header">
              <div>
                <code>{order.order_id.slice(0, 8)}…</code>
                <span className="approval-customer">{order.customer_name}</span>
              </div>
              <strong className="approval-total">
                ${parseFloat(order.total || 0).toFixed(2)}
              </strong>
            </div>

            <p className="approval-reason">{order.process_reason}</p>

            <ul className="approval-items">
              {(order.items || []).map((item, i) => (
                <li key={i}>
                  {item.name} × {item.qty} @ ${parseFloat(item.price || 0).toFixed(2)}
                </li>
              ))}
            </ul>

            <input
              className="approval-note"
              placeholder="Optional note for customer / audit log"
              value={notes[order.order_id] || ""}
              onChange={e => setNotes(prev => ({ ...prev, [order.order_id]: e.target.value }))}
            />

            <div className="approval-actions">
              <button
                className="btn-approve"
                disabled={acting === order.order_id}
                onClick={() => handleReview(order, "approve")}
              >
                {acting === order.order_id ? "…" : "Approve"}
              </button>
              <button
                className="btn-reject"
                disabled={acting === order.order_id}
                onClick={() => handleReview(order, "reject")}
              >
                Reject
              </button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
