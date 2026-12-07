// Explicitly mocked UI tests; no backend or Firebase requests.
import React from 'react';
import {beforeEach, expect, it, vi} from 'vitest';
import {render, screen} from '@testing-library/react';
import DiseaseDetection from '../src/pages/DiseaseDetection';

const mocks = vi.hoisted(() => ({diseaseApi: {getScans: vi.fn(), getDiseases: vi.fn()}}));
vi.mock('../src/api', () => mocks);
beforeEach(() => vi.resetAllMocks());

it('displays the API image_valid field for a classified scan', async () => {
  mocks.diseaseApi.getScans.mockResolvedValue({results: [{public_id: 'scan-1',
    predicted_disease: 'Yellow Rust', crop_detected: 'Wheat', image_valid: true,
    inference_status: 'CLASSIFIED', confidence: '0.7694', severity: 'MODERATE'}]});
  render(<DiseaseDetection />);
  expect(await screen.findByText('Yellow Rust')).toBeInTheDocument();
  expect(screen.getByText('Valid Image')).toBeInTheDocument();
});

it('keeps uncertain scans unclassified without inventing healthy or low-risk labels', async () => {
  mocks.diseaseApi.getScans.mockResolvedValue({results: [{public_id: 'scan-2',
    image_valid: true, inference_status: 'UNCLASSIFIED', confidence: null,
    rejection_reason: 'Wheat verification is unavailable.'}]});
  render(<DiseaseDetection />);
  expect(await screen.findByText('Not classified')).toBeInTheDocument();
  expect(screen.getByText('Uncertain')).toBeInTheDocument();
  expect(screen.getByText('Not assessed')).toBeInTheDocument();
  expect(screen.queryByText('Healthy / Clean')).not.toBeInTheDocument();
  expect(screen.queryByText('Low Risk')).not.toBeInTheDocument();
});
