import { useEffect, useState } from "react";
import axios from "axios";

interface Drive {
  serial_number: string;
  model: string;
  flag_count: number;
}

function App() {
  const [drives, setDrives] = useState<Drive[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [modelFilter, setModelFilter] = useState("");

  useEffect(() => {
    axios
      .get<Drive[]>("http://localhost:3001/api/drive-risk")
      .then((response) => {
        setDrives(response.data);
        setLoading(false);
      })
      .catch(() => {
        setError("Failed to load drive risk data. Is the API running?");
        setLoading(false);
      });
  }, []);

  const filteredDrives = modelFilter
    ? drives.filter((d) => d.model.includes(modelFilter))
    : drives;

  if (loading) return <p style={{ padding: "2rem" }}>Loading drive risk data...</p>;
  if (error) return <p style={{ padding: "2rem", color: "red" }}>{error}</p>;

  return (
    <div style={{ padding: "2rem", fontFamily: "sans-serif" }}>
      <h1 style={{ fontSize: "1.6rem" }}>DriveSentinel - Technician Replacement Queue</h1>
      <p>{filteredDrives.length} drives flagged, ranked by urgency (most warning signs first)</p>

      <input
        type="text"
        placeholder="Filter by model..."
        value={modelFilter}
        onChange={(e) => setModelFilter(e.target.value)}
        style={{ padding: "0.5rem", marginBottom: "1rem", width: "300px" }}
      />

      <table style={{ borderCollapse: "collapse", width: "100%" }}>
        <thead>
          <tr style={{ borderBottom: "2px solid #333" }}>
            <th style={{ textAlign: "left", padding: "0.5rem" }}>Serial Number</th>
            <th style={{ textAlign: "left", padding: "0.5rem" }}>Model</th>
            <th style={{ textAlign: "left", padding: "0.5rem" }}>Warning Flags</th>
          </tr>
        </thead>
        <tbody>
          {filteredDrives.map((drive) => (
            <tr key={drive.serial_number} style={{ borderBottom: "1px solid #ddd" }}>
              <td style={{ padding: "0.5rem" }}>{drive.serial_number}</td>
              <td style={{ padding: "0.5rem" }}>{drive.model}</td>
              <td style={{ padding: "0.5rem" }}>{drive.flag_count} / 5</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

export default App;