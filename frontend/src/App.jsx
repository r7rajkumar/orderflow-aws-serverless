import { useState } from "react";
import OrderForm from "./components/OrderForm";
import OrderList from "./components/OrderList";
import ApprovalQueue from "./components/ApprovalQueue";
import "./App.css";

export default function App() {
  const [view, setView]           = useState("orders");
  const [refresh, setRefresh]     = useState(0);
  const [lastOrder, setLastOrder] = useState(null);

  const handleSuccess = (order) => {
    setLastOrder(order);
    setTimeout(() => setRefresh(r => r + 1), 800);
  };

  return (
    <div className="app">
      <header>
        <h1>OrderFlow</h1>
        <p>AWS Serverless Order Processing Demo</p>
        <nav className="nav-tabs">
          <button
            className={view === "orders" ? "nav-tab active" : "nav-tab"}
            onClick={() => setView("orders")}
          >
            Place Order
          </button>
          <button
            className={view === "approvals" ? "nav-tab active" : "nav-tab"}
            onClick={() => setView("approvals")}
          >
            Approvals
          </button>
        </nav>
      </header>

      {lastOrder && view === "orders" && (
        <div className="toast">
          ✓ Order <strong>{lastOrder.order_id.slice(0, 8)}…</strong> accepted — processing async
        </div>
      )}

      <main>
        {view === "orders" ? (
          <>
            <OrderForm onSuccess={handleSuccess} />
            <div className="divider" />
            <div className="list-header">
              <OrderList refresh={refresh} />
              <button className="btn-refresh" onClick={() => setRefresh(r => r + 1)}>
                ↻ Refresh
              </button>
            </div>
          </>
        ) : (
          <>
            <ApprovalQueue refresh={refresh} />
            <button className="btn-refresh" onClick={() => setRefresh(r => r + 1)}>
              ↻ Refresh
            </button>
          </>
        )}
      </main>
    </div>
  );
}
