import express from "express";
import cors from "cors";
import { BigQuery } from "@google-cloud/bigquery";

const app = express();
const port = 3001;

app.use(cors());

const bigquery = new BigQuery({
  projectId: "drivesentinel-511514",
});

app.get("/api/drive-risk", async (req, res) => {
  try {
    const query = `
      SELECT serial_number, model, flag_count
      FROM \`drivesentinel-511514.drivesentinel.drive_risk\`
      ORDER BY flag_count DESC, serial_number
      LIMIT 200
    `;
    const [rows] = await bigquery.query({ query });
    res.json(rows);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: "Failed to fetch drive risk data" });
  }
});

app.listen(port, () => {
  console.log(`API running at http://localhost:${port}`);
});