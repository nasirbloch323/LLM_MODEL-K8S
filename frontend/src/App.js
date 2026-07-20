import React, { useState, useEffect } from 'react';
import axios from 'axios';
import './App.css';

const API_URL = '/api';

function App() {
  const [prompt, setPrompt] = useState('');
  const [response, setResponse] = useState('');
  const [history, setHistory] = useState([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  useEffect(() => {
    fetchHistory();
  }, []);

  const fetchHistory = async () => {
    try {
      const res = await axios.get(`${API_URL}/history`);
      setHistory(res.data.chats || []);
    } catch (err) {
      console.error('Failed to fetch history:', err);
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!prompt.trim()) return;

    setLoading(true);
    setError('');
    setResponse('');

    try {
      const res = await axios.post(`${API_URL}/chat`, { prompt });
      setResponse(res.data.response);
      fetchHistory();
    } catch (err) {
      setError(err.response?.data?.detail || 'Something went wrong');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="app">
      <header>
        <h1>🤖 LLM Chat App</h1>
        <p>Powered by Ollama + Kubernetes</p>
      </header>

      <main>
        <form onSubmit={handleSubmit} className="chat-form">
          <textarea
            value={prompt}
            onChange={(e) => setPrompt(e.target.value)}
            placeholder="Ask me anything..."
            rows={4}
          />
          <button type="submit" disabled={loading}>
            {loading ? 'Thinking...' : 'Send'}
          </button>
        </form>

        {error && <div className="error">{error}</div>}

        {response && (
          <div className="response">
            <h3>Response:</h3>
            <p>{response}</p>
          </div>
        )}

        <div className="history">
          <h3>Chat History</h3>
          {history.length === 0 ? (
            <p>No chats yet</p>
          ) : (
            <ul>
              {history.map((chat) => (
                <li key={chat.id}>
                  <strong>Q:</strong> {chat.prompt}
                  <br />
                  <strong>A:</strong> {chat.response?.substring(0, 100)}...
                  <br />
                  <small>{new Date(chat.created_at).toLocaleString()}</small>
                </li>
              ))}
            </ul>
          )}
        </div>
      </main>
    </div>
  );
}

export default App;
